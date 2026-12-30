import Foundation
import Sync
import Testing
import WordModel
import WordStore

@MainActor
struct SyncTests {
    private let server: TestServer
    private let mac: TestDevice
    private let phone: TestDevice

    init() throws {
        server = try TestServer()
        mac = try TestDevice(server)
        phone = try TestDevice(server)
    }

    private func syncAll() async throws {
        for device in [mac, phone, mac] { try await device.sync() }
    }

    private func shareWord(_ word: Word = Word(language: "en", headword: "go", meaning: "iść")) async throws {
        try mac.store.add(word)
        try await syncAll()
    }

    private func pause() async throws { try await Task.sleep(for: .milliseconds(3)) }

    private func expectSameWords(_ headwords: [String]) throws {
        #expect(try mac.headwords == headwords)
        #expect(try Set(mac.store.words()) == Set(server.store.words()))
        #expect(try Set(phone.store.words()) == Set(server.store.words()))
    }

    @Test func wordsAddedInTwoPlacesAreEverywhere() async throws {
        let word = Word(
            language: "ja", headword: "見つける", reading: "みつける", surface: "見つけました", partOfSpeech: "czasownik",
            meaning: "znaleźć\nodkryć", meaningSource: .dictionary, sentence: "鍵を見つけました。", origin: "Chrome",
            needsReview: true, isLearned: true, spokenForm: .reading)
        try mac.store.add(word)
        try phone.store.add(Word(language: "pl", headword: "kot"))
        let before = try mac.store.words()
        try await syncAll()
        try expectSameWords(["kot", "見つける"])
        #expect(try phone.word("見つける") == before[0])
    }

    @Test func editAndLearnedMarkTravel() async throws {
        try await shareWord()
        try phone.change("go") { $0.meaning = "jechać" }
        try await phone.sync()
        try await mac.sync()
        try mac.store.setLearned(true, for: mac.store.words())
        try await syncAll()
        try expectSameWords(["go"])
        let word = try #require(try phone.word("go"))
        #expect(word.meaning == "jechać" && word.isLearned)
    }

    @Test func laterEditWins() async throws {
        try await shareWord()
        try mac.change("go") { $0.meaning = "wcześniej" }
        try await pause()
        try phone.change("go") { $0.meaning = "później" }
        try await phone.sync()
        try await syncAll()
        try expectSameWords(["go"])
        #expect(try mac.word("go")?.meaning == "później")
    }

    @Test func learnedMarkDoesNotUndoEditMadeElsewhere() async throws {
        try await shareWord()
        try mac.change("go") { $0.meaning = "poprawione" }
        try await pause()
        try phone.store.setLearned(true, for: phone.store.words())
        try await phone.sync()
        try await syncAll()
        try expectSameWords(["go"])
        let word = try #require(try mac.word("go"))
        #expect(word.meaning == "poprawione" && word.isLearned)
    }

    @Test func deletedWordDisappearsEverywhere() async throws {
        try await shareWord()
        try phone.store.delete(phone.store.words())
        try await syncAll()
        try expectSameWords([])
        mac.restart()
        try await syncAll()
        try expectSameWords([])
    }

    @Test func wordEditedAfterItsDeletionStays() async throws {
        try await shareWord()
        try mac.store.delete(mac.store.words())
        try await pause()
        try phone.change("go") { $0.meaning = "jechać" }
        try await syncAll()
        try expectSameWords(["go"])
    }

    @Test func wordDeletedAfterItsEditDisappears() async throws {
        try await shareWord()
        try phone.change("go") { $0.meaning = "jechać" }
        try await pause()
        try mac.store.delete(mac.store.words())
        try await syncAll()
        try expectSameWords([])
    }

    @Test func sameWordAddedTwiceIsJoined() async throws {
        let old = Date(timeIntervalSince1970: 1000)
        let first = Word(
            language: "en", headword: "go", meaning: "iść", meaningSource: .dictionary, createdAt: old, modifiedAt: old)
        try mac.store.add(first)
        try phone.store.add(
            Word(language: "en", headword: "go", surface: "went", meaning: "pójść", meaningSource: .user, sentence: "She went."))
        try await phone.sync()
        try await syncAll()
        try expectSameWords(["go"])
        let joined = try #require(try phone.word("go"))
        #expect(joined.id == first.id && joined.createdAt == old && joined.modifiedAt > old)
        #expect([joined.meaning, joined.surface, joined.sentence] == ["pójść", "went", "She went."])
        try mac.store.delete(mac.store.words())
        try await syncAll()
        try expectSameWords([])
    }

    @Test func correctedMeaningIsNotReplacedByDictionary() async throws {
        let old = Date(timeIntervalSince1970: 1000)
        try mac.store.add(
            Word(
                language: "en", headword: "go", meaning: "moje", meaningSource: .user, sentence: "Go home.", createdAt: old,
                modifiedAt: old))
        try phone.store.add(
            Word(language: "en", headword: "go", meaning: "iść", meaningSource: .dictionary, sentence: "She went."))
        try await syncAll()
        try expectSameWords(["go"])
        #expect(try phone.word("go").map { [$0.meaning, $0.sentence] } == ["moje", "Go home."])
    }

    @Test func spellingsCanBeExchanged() async throws {
        try mac.store.add(Word(language: "en", headword: "first"))
        try mac.store.add(Word(language: "en", headword: "second"))
        try await syncAll()
        let ids = try mac.store.words().reduce(into: [:]) { $0[$1.headword] = $1.id }
        for (old, new) in [("first", "temporary"), ("second", "first"), ("temporary", "second")] {
            try mac.change(old) { $0.headword = new }
        }
        try await syncAll()
        try expectSameWords(["first", "second"])
        #expect(try phone.word("first")?.id == ids["second"])
        #expect(try phone.word("second")?.id == ids["first"])
    }

    @Test func wordCorrectedToOneKnownElsewhereIsJoinedWithIt() async throws {
        try await shareWord(Word(language: "en", headword: "gos"))
        try phone.store.add(Word(language: "en", headword: "go", sentence: "Go home."))
        try mac.change("gos") { $0.headword = "go" }
        try await syncAll()
        try expectSameWords(["go"])
        #expect(try mac.word("go")?.sentence == "Go home.")
    }

    @Test func deletedWordAddedElsewhereKeepsItsAnkiCard() async throws {
        try await shareWord()
        let id = try mac.word("go")?.id
        try mac.store.delete(mac.store.words())
        try await syncAll()
        try phone.store.add(Word(language: "en", headword: "go"))
        try await syncAll()
        try expectSameWords(["go"])
        #expect(try mac.word("go")?.id == id)
    }

    @Test func editsMadeWithoutConnectionAreSentLater() async throws {
        try await shareWord()
        server.isReachable = false
        try mac.store.add(Word(language: "en", headword: "house"))
        await #expect(throws: SyncError.unreachable) { try await mac.sync() }
        server.isReachable = true
        try await syncAll()
        try expectSameWords(["go", "house"])
    }

    @Test func editMadeDuringExchangeIsSentNextTime() async throws {
        let device = mac
        let server = server
        let session = SyncSession(store: mac.store) { request in
            let reply = try server.answer(request)
            if request.serverRun == nil { try device.store.add(Word(language: "en", headword: "meanwhile")) }
            return reply
        }
        try phone.store.add(Word(language: "en", headword: "go"))
        try await phone.sync()
        try await session.run()
        #expect(try server.store.words().count == 1)
        try await session.run()
        #expect(try server.store.words().count == 2)
    }

    @Test func wordBroughtBackAfterDeletionIsTheSameEverywhere() async throws {
        try await shareWord()
        let tablet = try TestDevice(server)
        try await tablet.sync()
        try mac.change("go") { $0.meaning = "z Maca" }
        try phone.change("go") { $0.meaning = "z telefonu" }
        try await phone.sync()
        try tablet.store.delete(tablet.store.words())
        try await tablet.sync()
        try mac.store.setLearned(true, for: mac.store.words())
        for device in [mac, phone, phone, mac, tablet] { try await device.sync() }
        let words = try server.store.words()
        #expect(words.map(\.meaning) == ["z telefonu"] && words.map(\.isLearned) == [true])
        #expect(try [mac, phone, tablet].map { try $0.store.words() } == [words, words, words])
    }

    @Test func laterEditDoesNotUndoMarksMadeElsewhere() async throws {
        try await shareWord(Word(language: "en", headword: "go", needsReview: true))
        try phone.store.setLearned(true, for: phone.store.words())
        try await phone.sync()
        var reviewed = try server.store.words()[0]
        reviewed.needsReview = false
        try server.store.update(reviewed, changesCard: false)
        try await pause()
        try mac.change("go") { $0.sentence = "Go home." }
        try await syncAll()
        let word = try #require(try mac.word("go"))
        #expect(word.isLearned && !word.needsReview && word.sentence == "Go home.")
        try expectSameWords(["go"])
    }

    @Test func restoredTextReplacesEditThatHasNotArrivedYet() async throws {
        try await shareWord(Word(language: "en", headword: "go", meaning: "iść"))
        try mac.store.backUp()
        try mac.store.add(Word(language: "en", headword: "house"))
        try phone.change("go") { $0.meaning = "pomyłka" }
        try await phone.sync()
        try mac.store.restore(try #require(mac.store.backups().first { $0.kind == .daily }))
        try await syncAll()
        #expect(try mac.word("go")?.meaning == "iść")
        try expectSameWords(["go"])
    }

    @Test func editOfWordJoinedMeanwhileIsKept() async throws {
        try mac.store.add(Word(language: "en", headword: "go"))
        try await pause()
        try phone.store.add(Word(language: "en", headword: "go"))
        try await phone.sync()
        try await pause()
        try phone.change("go") {
            $0.meaning = "moje"
            $0.meaningSource = .user
        }
        try await pause()
        try await syncAll()
        #expect(try mac.word("go")?.meaning == "moje")
        try expectSameWords(["go"])
    }

    @Test func nothingIsSentWhenNothingChanged() async throws {
        try await shareWord()
        for _ in 0..<2 { try await syncAll() }
        #expect(server.requests.suffix(3).flatMap(\.changes) == [])
        #expect(server.replies.suffix(3).flatMap(\.changes) == [])
        try mac.store.add(Word(language: "en", headword: "house"))
        try await mac.sync()
        #expect(server.requests.last?.changes.map(\.word.headword) == ["house"])
        #expect(server.replies.last?.changes.isEmpty == true)
    }

    @Test func serverWithOlderCopyIsJoinedAgain() async throws {
        try await shareWord()
        try server.store.backUp()
        try mac.store.add(Word(language: "en", headword: "house"))
        try await syncAll()
        let copy = try #require(server.store.backups().first)
        let restored = try TestServer(copyOf: copy)
        #expect(try restored.store.words().map(\.headword) == ["go"])
        let session = SyncSession(store: mac.store, exchange: server.answer)
        try await session.run()
        try restored.store.add(Word(language: "en", headword: "tree"))
        server.replaceStore(with: restored)
        try await session.run()
        #expect(try mac.headwords == ["go", "house", "tree"])
        #expect(try Set(server.store.words()) == Set(mac.store.words()))
    }

    @Test func restoredListReplacesListsElsewhere() async throws {
        try await shareWord()
        try mac.store.backUp()
        let copy = try #require(mac.store.backups().first)
        try phone.store.add(Word(language: "en", headword: "mistake"))
        try phone.store.delete([try #require(try phone.word("go"))])
        try await syncAll()
        try expectSameWords(["mistake"])
        try await pause()
        try mac.store.restore(copy)
        try await syncAll()
        try expectSameWords(["go"])
    }

    @Test func clockAheadDoesNotBlockLaterEdits() async throws {
        let ahead = Date(timeIntervalSinceNow: 3600)
        try await shareWord(Word(language: "en", headword: "go", createdAt: ahead, modifiedAt: ahead))
        let word = try #require(try mac.word("go"))
        try mac.store.merge([WordChange(word: word, changedAt: ahead, isDeleted: false)])
        try await syncAll()
        try phone.change("go") { $0.meaning = "iść" }
        try await syncAll()
        try expectSameWords(["go"])
        #expect(try mac.word("go")?.meaning == "iść")
        try mac.store.delete(mac.store.words())
        try await syncAll()
        try expectSameWords([])
    }
}
