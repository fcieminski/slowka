import Foundation
import Testing
import WordModel
import WordStore

struct BackupTests {
    private let folder = StoreFolder()

    private func addCopies(_ store: WordStore, _ names: [String]) throws -> String {
        try store.backUp()
        let today = try #require(try folder.backupNames().first)
        for name in names {
            try FileManager.default.copyItem(
                at: folder.backups.appending(path: today), to: folder.backups.appending(path: name))
        }
        return today
    }

    private func days(_ month: String) -> [String] { (1...30).map { String(format: "words-\(month)-%02d.sqlite", $0) } }

    @Test func dayHasOneCopyWithNewestWords() throws {
        let store = try folder.store()
        for headword in ["go", "house", "tree"] {
            try store.add(Word(language: "en", headword: headword))
            try store.backUp()
        }
        #expect(store.backups().map(\.wordCount) == [3])
        #expect(try folder.backupNames().count == 1)
    }

    @Test func unfinishedCopyDoesNotStopNextOne() throws {
        let store = try folder.storeWithWord()
        try FileManager.default.createDirectory(at: folder.backups, withIntermediateDirectories: true)
        try Data("half of a copy".utf8).write(to: folder.backups.appending(path: "unfinished.tmp"))
        try store.backUp()
        #expect(store.backups().map(\.wordCount) == [1])
        #expect(try folder.backupNames().count == 1)
    }

    @Test func failedCopyDoesNotTakeSpace() throws {
        try folder.addManyWords()
        let store = try folder.store()
        try Database(path: folder.database.path).execute(
            "DELETE FROM word WHERE headword = 'word 0'; PRAGMA wal_checkpoint(TRUNCATE)")
        var content = try Data(contentsOf: folder.database)
        content.erasePage()
        try content.write(to: folder.database, options: [])
        #expect(throws: DatabaseError.self) { try store.backUp() }
        #expect(try folder.backupNames() == [])
    }

    @Test func emptyDictionaryIsNotCopied() throws {
        let store = try folder.store()
        let word = Word(language: "en", headword: "go")
        try store.backUp()
        #expect(store.backups().isEmpty)
        try store.add(word)
        try store.backUp()
        try store.delete([word])
        try store.backUp()
        #expect(store.backups().map(\.wordCount) == [1])
    }

    @Test func oldestCopiesAreDeletedButNotFilesOfTheUser() throws {
        let store = try folder.storeWithWord()
        let older = days("2026-01")
        let own = ["my copy.sqlite", "words-2026-01-01 kopia.sqlite"]
        let today = try addCopies(store, older + own)
        try store.backUp()
        #expect(try folder.backupNames() == ([today] + own + older.dropFirst()).sorted())
    }

    @Test func newCopyStaysAlsoWhenOthersSeemLater() throws {
        let store = try folder.storeWithWord()
        let later = days("2099-01")
        let today = try addCopies(store, later)
        try store.backUp()
        #expect(try folder.backupNames() == ([today] + later.dropFirst()).sorted())
    }

    @Test(.needsFileLocks) func lockedOldCopyDoesNotStopNewOne() throws {
        let store = try folder.storeWithWord()
        let older = days("2026-01")
        _ = try addCopies(store, older)
        let locked = folder.backups.appending(path: older[0])
        try setLocked(true, locked)
        defer { try? setLocked(false, locked) }
        try store.add(Word(language: "en", headword: "house"))
        try store.backUp()
        #expect(store.backups().first?.wordCount == 2)
    }

    @Test func damagedCopyIsNotOffered() throws {
        try folder.addManyWords()
        let store = try folder.store()
        try store.backUp()
        let good = try #require(store.backups().first).file
        var content = try Data(contentsOf: good)
        content.erasePage()
        try content.write(to: folder.backups.appending(path: "words-2099-01-01.sqlite"))
        #expect(store.backups().map(\.file.lastPathComponent) == [good.lastPathComponent])
    }

    @Test func restoringDoesNotPushOutDays() throws {
        let store = try folder.storeWithWord()
        let older = days("2026-01")
        _ = try addCopies(store, older.dropLast())
        for headword in ["a", "b", "c"] {
            try store.add(Word(language: "en", headword: headword))
            try store.restore(try #require(store.backups().first { $0.file.lastPathComponent == older[0] }))
            try store.backUp()
        }
        #expect(try folder.backupNames().filter { $0.hasPrefix("words-") }.count == 30)
        #expect(store.backups().contains { $0.kind == .beforeRestore })
    }

    @Test func restoringPresentWordsDoesNothing() throws {
        let store = try folder.storeWithWord()
        try store.backUp()
        try store.restore(try #require(store.backups().first))
        #expect(try folder.backupNames().count == 1)
    }

    @Test func restoreKeepsIdentifiersOfDeletedWords() throws {
        let store = try folder.store()
        let word = Word(language: "en", headword: "go")
        try store.add(word)
        try store.add(Word(language: "en", headword: "house"))
        try store.delete([word])
        try store.backUp()
        let other = try WordStore(folder: folder.url.appending(path: "other"))
        try other.restore(try #require(store.backups().first))
        #expect(try other.add(Word(language: "en", headword: "go")).word.id == word.id)
    }

    @Test func restoreBringsBackWordsAndCanBeReversed() throws {
        let store = try folder.store()
        let old = Date(timeIntervalSince1970: 1000)
        let same = Word(language: "en", headword: "same", createdAt: old, modifiedAt: old)
        var edited = Word(language: "en", headword: "edited", meaning: "dobre", createdAt: old, modifiedAt: old)
        let deleted = Word(language: "en", headword: "deleted", createdAt: old, modifiedAt: old)
        let added = Word(language: "en", headword: "added")
        for word in [same, edited, deleted] { try store.add(word) }
        try store.backUp()
        try FileManager.default.moveItem(
            at: try #require(store.backups().first).file, to: folder.backups.appending(path: "kept.sqlite"))
        let kept = try #require(store.backups().first)

        let original = edited
        edited.meaning = "złe"
        edited = try store.update(edited)
        try store.delete([deleted])
        try store.add(added)
        let before = Set(try store.words())
        try store.restore(kept)

        let words = Dictionary(uniqueKeysWithValues: try store.words().map { ($0.headword, $0) })
        #expect(words.count == 3 && words["same"] == same && words["deleted"]!.modifiedAt > old)
        #expect(words["edited"]?.meaning == original.meaning && words["edited"]!.modifiedAt > old)
        #expect(try store.add(Word(language: "en", headword: "added")).word.id == added.id)

        let previous = try #require(store.backups().first { $0.kind == .beforeRestore })
        try store.restore(previous)
        #expect(Set(try store.words().map(\.headword)) == Set(before.map(\.headword)))
        #expect(try store.words().first { $0.id == edited.id }?.meaning == "złe")
    }

    @Test func restoreBringsBackLearnedWords() throws {
        let store = try folder.storeWithWord()
        try store.setLearned(true, for: store.words())
        try store.backUp()
        try store.setLearned(false, for: store.words())
        try store.restore(try #require(store.backups().first))
        #expect(try store.words().map(\.isLearned) == [true])
    }

    @Test func backupOfOlderVersionCanBeRestored() throws {
        let store = try folder.storeWithWord()
        let words = try store.words()
        try store.backUp()
        let backup = try #require(store.backups().first)
        try StoreFolder.makeVersionWithoutLearned(backup.file)
        try store.delete(words)
        try store.restore(backup)
        #expect(try store.words().map(\.id) == words.map(\.id))
    }

    @Test func restoreAllowsExchangedSpellings() throws {
        let store = try folder.store()
        var first = Word(language: "en", headword: "a")
        var second = Word(language: "en", headword: "b")
        try store.add(first)
        try store.add(second)
        try store.backUp()
        let backup = try #require(store.backups().first)
        first.headword = "c"
        try store.update(first)
        second.headword = "a"
        try store.update(second)
        first.headword = "b"
        try store.update(first)
        try store.restore(backup)
        #expect(try store.words().first { $0.id == first.id }?.headword == "a")
    }

    @Test func damagedCopyChangesNothing() throws {
        let store = try folder.storeWithWord()
        try store.backUp()
        let backup = try #require(store.backups().first)
        try Data.DAMAGED.write(to: backup.file)
        #expect(throws: DatabaseError.self) { try store.restore(backup) }
        #expect(try store.words().count == 1)
    }
}
