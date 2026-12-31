import Foundation
import Hummingbird
import HummingbirdTesting
import Sync
import Testing
import WordModel
import WordStore

@testable import SlowkaServer

private let EDITS_DURING_EXCHANGES = 400

@MainActor
struct SyncTests {
    struct Card: Decodable {
        let ruby: [RubySegment]
        let sentence: [SentencePiece]
        let otherEntries: [Word]
    }

    private let folder = TestFolder()
    private let macFolder = TestFolder()
    private let server: ServerApplication
    private let mac: WordStore

    init() throws {
        server = try .forTests(in: folder)
        mac = try WordStore(folder: macFolder.url)
    }

    private func test(_ work: @escaping @MainActor (URL) async throws -> Void) async throws {
        try await server.application(port: 0).test(.live) { client in
            try await work(try #require(URL(serverAddress: "localhost:\(client.port!)")))
        }
    }

    private func connect(to address: URL) async throws -> SyncClient {
        _ = try await server.account()
        return SyncClient(
            connection: try await SyncClient.signIn(to: address, email: TEST_ACCOUNT.EMAIL, password: TEST_ACCOUNT.PASSWORD))
    }

    private func websiteStore() async throws -> WordStore {
        try await server.stores.store(of: server.account().id)
    }

    @Test func macAndWebsiteShareWords() async throws {
        let words = [
            Word(language: "ja", headword: "見つける", reading: "みつける", sentence: "鍵を見つけました。", isLearned: true),
            Word(language: "pl", headword: "żółw"), Word(language: "zh", headword: "你好"),
        ]
        for word in words { try mac.add(word) }
        try await test { address in
            let client = try await connect(to: address)
            let session = SyncSession(store: mac, exchange: client.exchange)
            try await session.run()
            let website = try await websiteStore()
            #expect(try Set(website.words()) == Set(mac.words()))
            try website.add(Word(language: "en", headword: "go"))
            try website.delete(website.words().filter { $0.language == "zh" })
            try await session.run()
            #expect(try Set(website.words()) == Set(mac.words()))
            #expect(try mac.words().count == 3)
        }
    }

    @Test func longTextFromMacDoesNotHideReading() async throws {
        let long = String(repeating: "犬がいる。", count: WORD_LIMITS.SENTENCE)
        let store = try await websiteStore()
        let words = [
            Word(language: "ja", headword: "犬", reading: "いぬ", sentence: long),
            Word(
                language: "ja", headword: "猫", reading: "ねこ", meaning: String(repeating: "a", count: WORD_LIMITS.MEANING + 1),
                meaningSource: .user, sentence: "猫がいる。"),
        ]
        for word in words { try store.add(word) }
        try await server.application().test(.router) { client in
            let browser = TestBrowser(client: client).with(token: try await server.token())
            for word in words {
                let card: Card = try await browser.send(.get, "/api/words/\(word.id)").json()
                #expect(card.ruby == [RubySegment(base: word.headword, ruby: word.reading)])
                #expect(card.sentence.contains(where: \.isWord) == (word.sentence != long))
            }
        }
    }

    @Test(arguments: [\Word.headword, \.meaning, \.sentence, \.origin, \.language] as [WritableKeyPath<Word, String> & Sendable])
    func wordWithPiledMarksDoesNotStopSync(_ field: WritableKeyPath<Word, String> & Sendable) async throws {
        try await test { address in
            let client = try await connect(to: address)
            let website = try await websiteStore()
            let session = SyncSession(store: mac, exchange: client.exchange)
            let marks = String(repeating: "\u{E49}", count: WORD_LIMITS.MARKS_ON_LETTER)
            var word = Word(language: "en", headword: "spooky")
            word[keyPath: field] = "s\(marks)\(marks)pooky"
            try mac.add(word)
            try website.add(Word(language: "en", headword: "phone"))
            try await session.run()
            #expect(try website.words().first { $0.id == word.id }?[keyPath: field] == "s\(marks)pooky")
            #expect(try mac.words().count == 2)
            try mac.delete([word])
            try await session.run()
            #expect(try website.words().map(\.headword) == ["phone"])
            #expect(try mac.words().map(\.headword) == ["phone"])
        }
    }

    @Test func overlongWordIsShownWithoutAnalysis() async throws {
        let headword = String(repeating: "漢", count: WORD_LIMITS.SHORT_TEXT + 1)
        let word = Word(language: "ja", headword: headword, reading: "かん")
        try await websiteStore().add(word)
        try await server.application().test(.router) { client in
            let browser = TestBrowser(client: client).with(token: try await server.token())
            let card: Card = try await browser.send(.get, "/api/words/\(word.id)").json()
            #expect(card.ruby == [RubySegment(base: headword, ruby: "")])
            #expect(card.sentence.isEmpty && card.otherEntries.isEmpty)
        }
    }

    @Test(.timeLimit(.minutes(1))) func wordsFromMacCanBeOpenedOnWebsite() async throws {
        let long = String(repeating: "ż", count: WORD_LIMITS.SENTENCE + 1)
        let words = [
            Word(language: "pl", headword: "żółw", sentence: long), Word(language: "zh", headword: "你好"),
            Word(language: "hu", headword: "watch"),
            Word(language: "ja", headword: "龘", sentence: String(repeating: "龘は漢字で、", count: 10_000)),
            Word(language: "ja", headword: String(repeating: "漢", count: 10_000), reading: String(repeating: "か", count: 10_000)),
        ]
        for word in words { try mac.add(word) }
        try await test { address in
            let client = try await connect(to: address)
            try await SyncSession(store: mac, exchange: client.exchange).run()
        }
        try await server.application().test(.router) { client in
            let browser = TestBrowser(client: client).with(token: try await server.token())
            for word in words {
                let card: Card = try await browser.send(.get, "/api/words/\(word.id)").json()
                #expect(card.sentence.flatMap(\.segments).map(\.base).joined() == word.sentence)
                #expect(card.ruby.map(\.base).joined() == word.headword)
                #expect(try await browser.send(.patch, "/api/words/\(word.id)", ["meaning": "nowe"]).status == .ok)
            }
        }
    }

    @Test func longListIsAccepted() async throws {
        let sentence = String(repeating: "漢", count: 500)
        for number in 0..<1500 { try mac.add(Word(language: "ja", headword: "\(number)", sentence: sentence)) }
        try await test { address in
            let client = try await connect(to: address)
            try await SyncSession(store: mac, exchange: client.exchange).run()
            #expect(try await websiteStore().words().count == 1500)
        }
    }

    @Test func deletingWordsOnMacMakesRoomOnFullList() async throws {
        let sentence = String(repeating: "a", count: WORD_LIMITS.LIST_IN_BYTES / 10)
        for number in 0..<9 { try mac.add(Word(language: "en", headword: "\(number)", sentence: sentence)) }
        try await test { address in
            let client = try await connect(to: address)
            let session = SyncSession(store: mac, exchange: client.exchange)
            try await session.run()
            let website = try await websiteStore()
            let kept = try website.words()
            for number in 9..<12 { try mac.add(Word(language: "en", headword: "\(number)", sentence: sentence)) }
            await #expect(throws: SyncError.refused(MESSAGES.FULL_LIST)) { try await session.run() }
            #expect(try website.words() == kept)
            try mac.delete(mac.words().filter { ["0", "1", "2"].contains($0.headword) })
            try await session.run()
            #expect(try Set(website.words()) == Set(mac.words()))
        }
    }

    @Test func overfullListAcceptsDeletionsFromMac() async throws {
        let sentence = String(repeating: "a", count: WORD_LIMITS.LIST_IN_BYTES)
        try await test { address in
            let client = try await connect(to: address)
            let session = SyncSession(store: mac, exchange: client.exchange)
            let website = try await websiteStore()
            for headword in ["go", "big"] { try website.add(Word(language: "en", headword: headword, sentence: sentence)) }
            try await session.run()
            try mac.delete(mac.words().filter { $0.headword == "go" })
            try await session.run()
            #expect(try website.words().map(\.headword) == ["big"])
        }
    }

    @Test func repeatedWordIsRefused() async throws {
        let word = Word(language: "en", headword: "go")
        let changes = [0, 1].map { WordChange(word: word, changedAt: Date(timeIntervalSince1970: $0), isDeleted: false) }
        try await test { address in
            let client = try await connect(to: address)
            await #expect(throws: SyncError.notSlowka) {
                try await client.exchange(SyncRequest(serverRun: nil, after: 0, changes: changes))
            }
            #expect(try await websiteStore().words().isEmpty)
        }
    }

    @Test func signedOutMacGetsClearAnswer() async throws {
        try await test { address in
            let client = try await connect(to: address)
            try await client.signOut()
            await #expect(throws: SyncError.signedOut) {
                try await client.exchange(SyncRequest(serverRun: nil, after: 0, changes: []))
            }
            await #expect(throws: SyncError.refused(MESSAGES.WRONG_SIGN_IN)) {
                try await SyncClient.signIn(to: address, email: TEST_ACCOUNT.EMAIL, password: TEST_ACCOUNT.NEW_PASSWORD)
            }
        }
    }

    @Test func macIsNamedOnDeviceList() async throws {
        try await test { address in
            _ = try await connect(to: address)
            let token = try await server.token()
            let session = try #require(try server.accounts.store.session(token: token))
            #expect(try server.accounts.store.devices(of: session).contains { $0.name == "Kotobako na Macu" })
        }
    }

    @Test(arguments: [
        (HTTPResponse.Status.badRequest, #"{"error":{"message":"Coding key `code` not found."}}"#),
        (.unauthorized, "<html>"), (.notFound, "<html>"),
    ]) func otherServerIsRecognized(_ status: HTTPResponse.Status, _ body: String) async throws {
        let router = Router()
        router.post("api/session") { _, _ in Response(status: status, body: ResponseBody(byteBuffer: ByteBuffer(string: body))) }
        let other = Application(router: router, configuration: .init(address: .hostname("127.0.0.1", port: 0)))
        try await other.test(.live) { client in
            let address = try #require(URL(serverAddress: "localhost:\(client.port!)"))
            await #expect(throws: SyncError.notSlowka) {
                try await SyncClient.signIn(to: address, email: TEST_ACCOUNT.EMAIL, password: TEST_ACCOUNT.PASSWORD)
            }
        }
    }

    @Test func missingServerGetsClearAnswer() async throws {
        let address = try #require(URL(serverAddress: "localhost:1"))
        await #expect(throws: SyncError.unreachable) {
            try await SyncClient.signIn(to: address, email: TEST_ACCOUNT.EMAIL, password: TEST_ACCOUNT.PASSWORD)
        }
    }

    @Test func editsMadeDuringEmptyExchangesArrive() async throws {
        let account = try await server.account().id
        let stores = server.stores
        let run = UUID()
        let session = SyncSession(store: mac) { try await stores.store(of: account).answer($0, serverRun: run) }
        let edits = Task.detached {
            for number in 0..<EDITS_DURING_EXCHANGES {
                _ = try await stores.change(account) { try $0.add(Word(language: "en", headword: "word\(number)")) }
            }
        }
        for _ in 0..<EDITS_DURING_EXCHANGES { try await session.run() }
        try await edits.value
        try await session.run()
        let words = try await websiteStore().words()
        #expect(try words.count == EDITS_DURING_EXCHANGES && Set(mac.words()) == Set(words))
    }

    @Test func exchangeWithoutChangesMakesNoCopy() async throws {
        try await test { address in
            let client = try await connect(to: address)
            try await websiteStore().add(Word(language: "en", headword: "house"))
            _ = try await client.exchange(SyncRequest(serverRun: nil, after: 0, changes: []))
            #expect(try await !websiteStore().hasBackups)
            try mac.add(Word(language: "en", headword: "go"))
            try await SyncSession(store: mac, exchange: client.exchange).run()
            #expect(try await websiteStore().hasBackups)
        }
    }
}
