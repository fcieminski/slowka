import Foundation
import Lexicon
import TestSupport
import Testing
import WordModel
import WordStore

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionary.IS_BUILT, "\(TestDictionary.HOW_TO_BUILD)"))
struct BackupTests {
    private static let DAMAGED = Data("damaged".utf8)

    private let folder = TemporaryFolder()

    private var database: URL { folder.url.appending(path: "slowka.sqlite") }

    private func open(confirmRestore: (WordBackup) -> Bool) throws -> AppModel? {
        try AppModel.openOfferingRestore(
            folder: folder.url, lexicon: Lexicon(path: TestDictionary.PATH), confirmRestore: confirmRestore)
    }

    @Test func everyChangeIsBackedUp() throws {
        let model = try AppModel.forTests(
            in: folder, words: [Word(language: "en", headword: "house"), Word(language: "ja", headword: "家")])
        #expect(model.backups().map(\.wordCount) == [2])
        model.step { $0.delete($0.selectedWord!) }
        #expect(model.backups().map(\.wordCount) == [1])
        model.undoManager.undo()
        #expect(model.backups().map(\.wordCount) == [2])
    }

    @Test func oldWordsAreBackedUpAtStart() throws {
        try WordStore(folder: folder.url).add(Word(language: "en", headword: "house"))
        #expect(try AppModel.forTests(in: folder).backups().map(\.wordCount) == [1])
    }

    @Test func restoredWordsAppearAndOldUndoStepsAreGone() throws {
        let model = try AppModel.forTests(in: folder, words: [Word(language: "en", headword: "house")])
        let today = try #require(model.backups().first)
        try FileManager.default.copyItem(at: today.file, to: model.backupFolderURL.appending(path: "older.sqlite"))
        let older = try #require(model.backups().first { $0.file.lastPathComponent == "older.sqlite" })
        model.step { $0.add(Word(language: "ja", headword: "家")) }
        model.restore(older)
        #expect(model.words.map(\.headword) == ["house"])
        #expect(model.tab == .language("en"))
        #expect(!model.undoManager.canUndo)
        #expect(model.backups().map(\.wordCount).sorted() == [1, 1, 2])
        #expect(try AppModel.forTests(in: folder).words == model.words)
    }

    @Test(arguments: [true, false])
    func damagedFileIsReplacedByNewestBackupOnlyWithConsent(isConfirmed: Bool) throws {
        do {
            let model = try AppModel.forTests(in: folder, words: [Word(language: "en", headword: "house")])
            let older = model.backupFolderURL.appending(path: "words-2026-01-01.sqlite")
            try FileManager.default.copyItem(at: model.backups()[0].file, to: older)
            try FileManager.default.setAttributes(
                [.modificationDate: Date(timeIntervalSinceNow: -86_400)], ofItemAtPath: older.path)
            model.step { $0.add(Word(language: "en", headword: "tree")) }
        }
        try Self.DAMAGED.write(to: database)
        var offered: Int?
        let opened = try open {
            offered = $0.wordCount
            return isConfirmed
        }
        #expect(offered == 2)
        #expect(opened?.words.map(\.headword) == (isConfirmed ? ["tree", "house"] : nil))
        if !isConfirmed { #expect(try Data(contentsOf: database) == Self.DAMAGED) }
    }

    @Test func backupIsNotOfferedForGoodFile() throws {
        do {
            let store = try WordStore(folder: folder.url)
            try store.add(Word(language: "en", headword: "house"))
            try store.backUp()
        }
        let other = try Database(path: database.path)
        try other.execute("PRAGMA locking_mode = EXCLUSIVE; BEGIN EXCLUSIVE; DELETE FROM word; ROLLBACK;")
        var isAsked = false
        #expect(throws: WordStoreError.self) {
            try open { _ in
                isAsked = true
                return true
            }
        }
        #expect(!isAsked)
        try other.execute("SELECT 1")
    }

    @Test func damagedFileWithoutBackupIsAnError() throws {
        try Self.DAMAGED.write(to: database)
        #expect(throws: WordStoreError.self) { try open { _ in true } }
    }

    @Test func failedBackupDoesNotStopSaving() async throws {
        let model = try AppModel.forTests(in: folder)
        try Data().write(to: model.backupFolderURL)
        let failures = FailureLog(of: model)
        for headword in ["go", "house"] { model.step { $0.add(Word(language: "en", headword: headword)) } }
        for _ in 0..<100 where failures.messages.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        #expect(model.words.count == 2)
        #expect(failures.messages.count == 1)
        #expect(failures.messages.first?.hasPrefix(AppModel.TEXTS.BACKUP_FAILED) == true)
    }
}
