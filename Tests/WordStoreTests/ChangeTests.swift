import Foundation
import Testing
import WordModel
import WordStore

struct ChangeTests {
    private static let FULL_WORD = Word(
        language: "ja", headword: "行く", reading: "いく", surface: "行った", partOfSpeech: "czasownik", meaning: "iść",
        meaningSource: .user, sentence: "学校に行った。", origin: "Chrome", needsReview: true, spokenForm: .reading)

    private let folder = StoreFolder()

    @Test func thousandsOfDeletionsAreMergedQuickly() throws {
        let time = Date(timeIntervalSince1970: 1000)
        let deletions = (0..<20_000).map {
            WordChange(word: Word(language: "en", headword: "\($0)"), changedAt: time, isDeleted: true)
        }
        let store = try folder.store()
        let duration = try ContinuousClock().measure { for _ in 0..<2 { try store.merge(deletions) } }
        #expect(duration < .seconds(5))
    }

    @Test func everyKindOfEditIsNoticed() throws {
        let store = try folder.storeWithWord()
        let edits: [(WordStore) throws -> Void] = [
            { try $0.add(Word(language: "en", headword: "house")) },
            { store in
                var word = try store.words()[0]
                word.meaning = "nowe"
                try store.update(word)
            },
            { store in
                var word = try store.words()[0]
                word.needsReview = true
                try store.update(word, changesCard: false)
            },
            { try $0.setLearned(true, for: [$0.words()[0]]) },
            { try $0.delete([$0.words()[0]]) },
        ]
        for edit in edits {
            let revision = try store.revision()
            #expect(try store.changes(after: revision).isEmpty)
            try edit(store)
            #expect(try store.changes(after: revision).count == 1)
        }
    }

    @Test func fileOfOlderVersionGetsTimesOfItsWords() throws {
        let store = try folder.storeWithWord()
        let kept = try store.words()[0]
        let deleted = try store.add(Word(language: "en", headword: "house")).word
        try store.delete([deleted])
        try StoreFolder.makeVersionWithoutChanges(folder.database)
        let changes = try folder.store().changes(after: 0)
        #expect(changes.filter { !$0.isDeleted } == [WordChange(word: kept, changedAt: kept.modifiedAt, isDeleted: false)])
        let deletion = try #require(changes.first { $0.isDeleted })
        #expect(deletion.word.id == deleted.id && deletion.word.headword == "house")
        #expect(deletion.changedAt == Date(timeIntervalSince1970: 0))
    }

    @Test func editOfWordFromClockAheadIsNewerForAnki() throws {
        let store = try folder.store()
        let ahead = Date(timeIntervalSinceNow: 3600)
        let word = try store.add(Word(language: "en", headword: "go", createdAt: ahead, modifiedAt: ahead)).word
        #expect(try store.update(word).modifiedAt > ahead)
    }

    @Test func receivedChangeKeepsItsTime() throws {
        let store = try folder.store()
        let time = Date(timeIntervalSince1970: 2000)
        let word = Word(language: "en", headword: "go", createdAt: time, modifiedAt: time)
        let change = WordChange(word: word, changedAt: time, isDeleted: false)
        try store.merge([change])
        #expect(try store.changes(after: 0) == [change])
        let revision = try store.revision()
        try store.merge([change])
        #expect(try store.revision() == revision)
    }

    @Test func failedMergeChangesNothing() throws {
        let store = try folder.storeWithWord()
        let words = try store.words()
        let twice = Word(language: "en", headword: "house")
        var second = twice
        second.headword = "tree"
        let changes = [twice, second].map { WordChange(word: $0, changedAt: Date(), isDeleted: false) }
        #expect(throws: (any Error).self) { try store.merge(changes) }
        #expect(try store.words() == words)
    }

    @Test func changesFromTheSameMomentEndTheSameOnBothSides() throws {
        let otherFolder = StoreFolder()
        let stores = try [folder.store(), otherFolder.store()]
        let time = Date(timeIntervalSince1970: 2000)
        let word = Word(language: "en", headword: "go", createdAt: time, modifiedAt: time)
        let deleted = Word(language: "en", headword: "house", createdAt: time, modifiedAt: time)
        var other = word
        other.meaning = "iść"
        other.isLearned = true
        try stores[0].merge([word, deleted].map { WordChange(word: $0, changedAt: time, isDeleted: false) })
        try stores[1].merge([
            WordChange(word: other, changedAt: time, isDeleted: false),
            WordChange(word: deleted, changedAt: time, isDeleted: true),
        ])
        let changes = try stores.map { try $0.changes(after: 0) }
        try stores[0].merge(changes[1])
        try stores[1].merge(changes[0])
        #expect(try stores[0].words().count == 2)
        #expect(try Set(stores[0].words()) == Set(stores[1].words()))
    }

    @Test(arguments: Word.TEXT_FIELDS.indices) func everyFieldIsMergedAndUndone(position: Int) throws {
        let field = Word.TEXT_FIELDS[position]
        let time = Date(timeIntervalSince1970: 2000)
        let word = Word(language: "en", headword: "go", createdAt: time, modifiedAt: time)
        var edited = word
        field.copy(Self.FULL_WORD, &edited)
        #expect(edited != word)
        let otherFolder = StoreFolder()
        let stores = try [folder.store(), otherFolder.store()]
        for (store, word) in zip(stores, [word, edited]) {
            try store.merge([WordChange(word: word, changedAt: time, isDeleted: false)])
        }
        try stores[0].merge(stores[1].changes(after: 0))
        try stores[1].merge(stores[0].changes(after: 0))
        #expect(try stores[0].words() == stores[1].words())
        edited.undoEdit(from: word, to: edited)
        #expect(edited == word)
    }

    @Test func undoneReviewLeavesOtherFields() {
        var word = Self.FULL_WORD
        word.needsReview = false
        word.isLearned = true
        word.undoEdit(from: Self.FULL_WORD, to: word)
        #expect(word.needsReview && word.isLearned)
    }

    @Test func copyBeforeSyncIsMarked() throws {
        let store = try folder.store()
        try store.backUpBeforeSync()
        #expect(!store.hasBackups)
        try store.add(Word(language: "en", headword: "go"))
        try store.backUpBeforeSync()
        #expect(store.backups().map(\.kind) == [.beforeSync])
    }
}
