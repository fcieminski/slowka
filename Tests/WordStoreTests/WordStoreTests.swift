import Foundation
import Testing
import WordModel
import WordStore

struct WordStoreTests {
    private let folder = StoreFolder()

    @Test func wordSurvivesRestart() throws {
        let word = Word(
            language: "ja", headword: "見つける", reading: "みつける", surface: "見つけました", partOfSpeech: "czasownik",
            meaning: "znaleźć\nodkryć", meaningSource: .dictionary, sentence: "鍵を見つけました。", origin: "Chrome",
            needsReview: true, isLearned: true, spokenForm: .reading, createdAt: Date(timeIntervalSince1970: 1000),
            modifiedAt: Date(timeIntervalSince1970: 2000))
        try folder.store().add(word)
        #expect(try folder.store().words() == [word])
    }

    @Test func sameWordIsKeptOnceAndGainsSentence() throws {
        let store = try folder.storeWithWord()
        let again = Word(language: "en", headword: "go", surface: "went", sentence: "She went home.")
        guard case .existing(let word, gainedSentence: true) = try store.add(again) else {
            Issue.record("adding it again should find the existing word")
            return
        }
        #expect(word.surface == "went")
        #expect(try store.words().count == 1)
    }

    @Test func sameSpellingInAnotherLanguageIsAnotherWord() throws {
        let store = try folder.store()
        try store.add(Word(language: "en", headword: "pet"))
        try store.add(Word(language: "pl", headword: "pet"))
        #expect(try store.words().count == 2)
    }

    @Test func failureUndoesEveryChangeInTransaction() throws {
        let store = try folder.storeWithWord()
        let words = try store.words()
        #expect(throws: CancellationError.self) {
            try store.transaction {
                try store.add(Word(language: "en", headword: "come"))
                try store.delete(words)
                throw CancellationError()
            }
        }
        #expect(try store.words() == words)
    }

    @Test func everyDeletionMakesListSmaller() throws {
        let store = try folder.store()
        for number in 0..<50 { try store.add(Word(language: "en", headword: "\(number)", meaning: "x")) }
        for word in try store.words() {
            let size = try store.sizeInBytes()
            try store.delete([word])
            #expect(try store.sizeInBytes() < size)
        }
    }

    @Test func editMovesModificationTime() throws {
        let store = try folder.store()
        var word = Word(language: "en", headword: "go", modifiedAt: Date(timeIntervalSince1970: 0))
        try store.add(word)
        word.meaning = "iść"
        #expect(try store.update(word).modifiedAt > Date(timeIntervalSinceNow: -5))
        #expect(try store.words().first?.meaning == "iść")
    }

    @Test func learnedWordKeepsItsCardAndModificationTime() throws {
        let store = try folder.store()
        let old = Date(timeIntervalSince1970: 1000)
        let words = ["go", "house", "tree"].map { Word(language: "en", headword: $0, createdAt: old, modifiedAt: old) }
        for word in words { try store.add(word) }
        try store.setLearned(true, for: [words[0], words[2]])
        #expect(Set(try folder.store().words().filter(\.isLearned).map(\.headword)) == ["go", "tree"])
        try store.setLearned(false, for: [words[0], words[2]])
        #expect(Set(try store.words()) == Set(words))
    }

    @Test func fileOfOlderVersionKeepsItsWords() throws {
        let words = try folder.storeWithWord().words()
        try StoreFolder.makeVersionWithoutLearned(folder.database)
        let store = try folder.store()
        #expect(try store.words() == words)
        try store.setLearned(true, for: words)
        #expect(try folder.store().words().map(\.isLearned) == [true])
    }

    @Test func editCannotMakeDuplicate() throws {
        let store = try folder.storeWithWord()
        var other = Word(language: "en", headword: "went")
        try store.add(other)
        other.headword = "go"
        #expect(throws: WordStoreError.self) { try store.update(other) }
    }

    @Test func wordAddedAgainKeepsItsIdentifier() throws {
        let store = try folder.store()
        let word = Word(language: "ja", headword: "猫", reading: "ねこ")
        try store.add(word)
        try store.delete([word])
        #expect(try store.words().isEmpty)
        let again = try folder.store().add(Word(language: "ja", headword: "猫", reading: "ねこ", meaning: "kot")).word
        #expect(again.id == word.id && again.meaning == "kot")
        #expect(try store.words().map(\.id) == [word.id])
        #expect(try store.add(Word(language: "en", headword: "猫")).word.id != word.id)
    }

    @Test func identifierIsNotUsedTwice() throws {
        let store = try folder.store()
        var word = Word(language: "en", headword: "go")
        try store.add(word)
        try store.delete([word])
        word = try store.add(Word(language: "en", headword: "go")).word
        word.headword = "went"
        try store.update(word)
        #expect(try store.add(Word(language: "en", headword: "go")).word.id != word.id)
        #expect(try store.words().count == 2)
    }
}
