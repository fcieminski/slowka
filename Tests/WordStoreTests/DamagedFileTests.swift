import Foundation
import Testing
import WordModel
import WordStore

struct DamagedFileTests {
    private let folder = StoreFolder()

    private func backupOfWord() throws -> WordBackup {
        try folder.storeWithWord().backUp()
        return try #require(WordStore.backups(in: folder.url).first)
    }

    @Test func damagedFileIsExplainedAndLeftAlone() throws {
        let content = Data(String(repeating: "not a database ", count: 100).utf8)
        try content.write(to: folder.database)
        let error = #expect(throws: WordStoreError.self) { try folder.store() }
        #expect(error?.errorDescription == "Nie udało się otworzyć pliku z Twoimi słowami.")
        #expect(error?.recoverySuggestion?.contains(folder.url.path) == true)
        #expect(try Data(contentsOf: folder.database) == content)
    }

    @Test(arguments: [true, false])
    func partlyDamagedFileIsLeftAlone(isEmpty: Bool) throws {
        try folder.addManyWords()
        var content = isEmpty ? Data() : try Data(contentsOf: folder.database)
        if !isEmpty { content.erasePage() }
        try content.write(to: folder.database)
        #expect(throws: WordStoreError.self) { try folder.store() }
        #expect(try Data(contentsOf: folder.database) == content)
    }

    @Test func fileThatIsOnlyLockedIsNotDamaged() throws {
        _ = try folder.storeWithWord()
        let other = try Database(path: folder.database.path)
        try other.execute("PRAGMA locking_mode = EXCLUSIVE; BEGIN EXCLUSIVE; DELETE FROM word; ROLLBACK;")
        let error = #expect(throws: WordStoreError.self) { try folder.store() }
        guard case .unreadable(_, _, isDamaged: false) = error else {
            Issue.record("\(String(describing: error))")
            return
        }
        #expect(error?.recoverySuggestion?.contains("jest teraz niedostępny") == true)
        try other.execute("SELECT 1")
    }

    @Test func copyTakesPlaceOfDamagedFile() throws {
        let backup = try backupOfWord()
        for file in [folder.database, folder.journal] { try Data.DAMAGED.write(to: file) }
        try WordStore.replaceDamagedFile(in: folder.url, with: backup)
        #expect(try folder.store().words().map(\.headword) == ["go"])
        let kept = try FileManager.default.contentsOfDirectory(atPath: folder.url.path).filter { $0.hasPrefix("slowka-damaged-") }
        for ending in [".sqlite", ".sqlite-wal"] {
            let name = try #require(kept.first { $0.hasSuffix(ending) })
            #expect(try Data(contentsOf: folder.url.appending(path: name)) == .DAMAGED)
        }
    }

    @Test(.needsFileLocks) func lockedCopyCanTakePlaceOfDamagedFile() throws {
        let backup = try backupOfWord()
        try setLocked(true, backup.file)
        defer { try? setLocked(false, backup.file) }
        try Data.DAMAGED.write(to: folder.database)
        try WordStore.replaceDamagedFile(in: folder.url, with: backup)
        #expect(try folder.store().words().map(\.headword) == ["go"])
    }

    @Test(.needsFileLocks) func failedReplacementLeavesDamagedFileInPlace() throws {
        let backup = try backupOfWord()
        for file in [folder.database, folder.journal] { try Data.DAMAGED.write(to: file) }
        try setLocked(true, folder.journal)
        defer { try? setLocked(false, folder.journal) }
        #expect(throws: (any Error).self) { try WordStore.replaceDamagedFile(in: folder.url, with: backup) }
        #expect(try Data(contentsOf: folder.database) == .DAMAGED)
    }
}
