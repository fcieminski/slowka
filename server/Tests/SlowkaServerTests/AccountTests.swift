import Foundation
import HTTPTypes
import Hummingbird
import HummingbirdTesting
import Testing
import WordModel

@testable import SlowkaServer

@Suite struct AccountTests {
    struct Card: Decodable {
        struct Device: Decodable {
            let id: String
            let name: String
            let isCurrent: Bool
        }
        let email: String
        let devices: [Device]
        let languages: [String]
        let dictionaries: [String]
    }

    let folder = TestFolder()
    let server: ServerApplication
    let maxGuesses = ATTEMPT_RULES.PASSWORDS_FROM_ADDRESS.maxAttempts

    init() throws { server = try .forTests(in: folder) }

    private func test(_ work: @escaping @Sendable (TestBrowser) async throws -> Void) async throws {
        try await server.application().test(.router) { try await work(TestBrowser(client: $0)) }
    }

    private func signIn(
        _ browser: TestBrowser, email: String = TEST_ACCOUNT.EMAIL, password: String = TEST_ACCOUNT.PASSWORD
    ) async throws -> TestResponse {
        try await browser.send(.post, "/api/session", ["email": email, "password": password])
    }

    private func setPassword(_ browser: TestBrowser, code: String, password: String) async throws -> TestResponse {
        let body = ["email": TEST_ACCOUNT.EMAIL, "code": code, "password": password]
        return try await browser.send(.put, "/api/password", body)
    }

    private func code() throws -> String { try server.accounts.store.createCode(for: #require(Email(TEST_ACCOUNT.EMAIL))).text }

    private func status(_ browser: TestBrowser) async throws -> HTTPResponse.Status {
        try await browser.send(.get, "/api/words").status
    }

    @Test func accountIsCreatedWithCodeAndUsedWithPassword() async throws {
        try await test { browser in
            let created = try await setPassword(browser, code: code(), password: TEST_ACCOUNT.PASSWORD)
            #expect(created.status == .noContent)
            #expect(try await status(browser.with(created)) == .ok)
            let signedIn = try await signIn(browser, email: " ALA@example.com ")
            #expect(try await status(browser.with(signedIn)) == .ok)
        }
    }

    @Test func wrongPasswordAndUnknownAddressGetTheSameAnswer() async throws {
        _ = try await server.account()
        try await test { browser in
            let wrong = try await signIn(browser, password: TEST_ACCOUNT.WRONG_PASSWORD)
            let unknown = try await signIn(browser, email: TEST_ACCOUNT.OTHER_EMAIL)
            #expect(wrong.status == .forbidden && unknown.status == .forbidden)
            #expect(wrong.body == unknown.body && wrong.headers[.setCookie] == nil)
        }
    }

    @Test func guessingIsStoppedForUnknownAddressToo() async throws {
        try await test { browser in
            var statuses: [HTTPResponse.Status] = []
            for _ in 0...maxGuesses { statuses.append(try await signIn(browser).status) }
            #expect(Set(statuses.dropLast()) == [.forbidden] && statuses.last == .tooManyRequests)
        }
    }

    @Test func guessingIsStoppedOnUnlockedDeviceToo() async throws {
        let token = try await server.token()
        try await test { browser in
            let browser = browser.with(token: token)
            let guess = ["password": TEST_ACCOUNT.WRONG_PASSWORD, "newPassword": TEST_ACCOUNT.NEW_PASSWORD]
            for _ in 0..<maxGuesses { _ = try await browser.send(.put, "/api/account/password", guess) }
            #expect(try await browser.send(.put, "/api/account/password", guess).status == .tooManyRequests)
            #expect(try await browser.send(.post, "/api/account/deletion", guess).status == .tooManyRequests)
        }
    }

    @Test func newPasswordCanBeSetAfterTooManyGuesses() async throws {
        _ = try await server.account()
        try await test { browser in
            for _ in 0..<maxGuesses { _ = try await signIn(browser, password: TEST_ACCOUNT.WRONG_PASSWORD) }
            #expect(try await signIn(browser).status == .tooManyRequests)
            let reply = try await setPassword(browser, code: code(), password: TEST_ACCOUNT.NEW_PASSWORD)
            #expect(try await browser.with(reply).send(.get, "/api/account").status == .ok)
        }
    }

    @Test func parallelGuessesAreCountedToo() async throws {
        _ = try await server.account()
        try await test { browser in
            let statuses = try await withThrowingTaskGroup(of: HTTPResponse.Status.self) { group in
                for _ in 0..<50 { group.addTask { try await signIn(browser, password: TEST_ACCOUNT.WRONG_PASSWORD).status } }
                return try await group.reduce(into: []) { $0.append($1) }
            }
            #expect(statuses.count { $0 == .forbidden } == maxGuesses)
        }
    }

    @Test(arguments: ["", "dziewięć!", "1234567890", "QwertyUiop", String(repeating: "a", count: 1001)]) func weakPasswordIsRejected(_ password: String) async throws {
        try await test { browser in
            let code = try code()
            #expect(try await setPassword(browser, code: code, password: password).status == .unprocessableContent)
            #expect(try await setPassword(browser, code: code, password: TEST_ACCOUNT.PASSWORD).status == .noContent)
        }
    }

    @Test func passwordCannotBeSetWithoutCode() async throws {
        _ = try await server.account()
        try await test { browser in
            let reply = try await setPassword(browser, code: "ABCDE-FGHJK", password: TEST_ACCOUNT.NEW_PASSWORD)
            #expect(reply.status == .forbidden && reply.headers[.setCookie] == nil)
            #expect(try await signIn(browser).status == .noContent)
        }
    }

    @Test func passwordCanBeChanged() async throws {
        let (mine, other) = (try await server.token(), try await server.token())
        try await test { browser in
            let browser = browser.with(token: mine)
            let wrong = ["password": TEST_ACCOUNT.WRONG_PASSWORD, "newPassword": TEST_ACCOUNT.NEW_PASSWORD]
            let right = ["password": TEST_ACCOUNT.PASSWORD, "newPassword": TEST_ACCOUNT.NEW_PASSWORD]
            let weak = ["password": TEST_ACCOUNT.PASSWORD, "newPassword": "1234567890"]
            #expect(try await browser.send(.put, "/api/account/password", weak).status == .unprocessableContent)
            let refused = try await browser.send(.put, "/api/account/password", wrong)
            let accepted = try await browser.send(.put, "/api/account/password", right)
            #expect(refused.status == .forbidden && accepted.status == .noContent)
            #expect(try await status(browser) == .ok)
            #expect(try await status(browser.with(token: other)) == .unauthorized)
            #expect(try await signIn(browser).status == .forbidden)
            #expect(try await signIn(browser, password: TEST_ACCOUNT.NEW_PASSWORD).status == .noContent)
        }
    }

    @Test func lostDeviceCanBeSignedOut() async throws {
        let (mine, lost) = (try await server.token(device: "Mac"), try await server.token(device: "iPhone"))
        try await test { browser in
            let browser = browser.with(token: mine)
            let card: Card = try await browser.send(.get, "/api/account").json()
            #expect(card.email == TEST_ACCOUNT.EMAIL && card.devices.count == 2)
            let device = try #require(card.devices.first { !$0.isCurrent })
            #expect(device.name == "iPhone")
            #expect(try await browser.send(.delete, "/api/account/devices/\(device.id)").status == .noContent)
            #expect(try await status(browser.with(token: lost)) == .unauthorized)
            #expect(try await status(browser) == .ok)
        }
    }

    @Test(arguments: [
        ("Mozilla/5.0 (iPhone; CPU iPhone OS 26_0 like Mac OS X) Safari/604.1", "iPhone"),
        ("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) Chrome/140.0", "Przeglądarka na Macu"),
        ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/140.0", "Przeglądarka na Windowsie"),
        ("Kotobako for Windows", "Kotobako na Windowsie"),
        ("Mozilla/5.0 (Linux; Android 16) Chrome/140.0 Mobile", "Android"), ("curl/8", "Inne urządzenie"),
    ]) func deviceIsNamed(_ userAgent: String, _ name: String) async throws {
        _ = try await server.account()
        try await test { browser in
            var browser = browser
            browser.userAgent = userAgent
            browser = browser.with(try await signIn(browser))
            #expect(try await browser.send(.get, "/api/account").json(Card.self).devices.map(\.name) == [name])
        }
    }

    @Test func everyAccountChoosesItsDictionaries() async throws {
        struct Reply: Decodable {
            struct Card: Decodable { let word: Word }
            let card: Card
        }
        let (mine, other) = (try await server.token(), try await server.token(of: TEST_ACCOUNT.OTHER_EMAIL))
        try await test { browser in
            func language(_ token: String) async throws -> String {
                let reply = try await browser.with(token: token).send(.post, "/api/lookup", ["text": "madrugada"])
                return try reply.json(Reply.self).card.word.language
            }
            let account = try await browser.with(token: mine).send(.get, "/api/account").json(Card.self)
            #expect(account.languages == ["ja", "en", "pl"])
            #expect(account.dictionaries.contains("es"))
            for (method, language) in [(HTTPRequest.Method.put, "es"), (.put, "es"), (.delete, "pl"), (.delete, "pl")] {
                let reply = try await browser.with(token: mine).send(method, "/api/account/languages/\(language)")
                #expect(reply.status == .noContent)
            }
            let changed = try await browser.with(token: mine).send(.get, "/api/account").json(Card.self)
            #expect(changed.languages == ["ja", "en", "es"])
            #expect(try await language(mine) == "es")
            #expect(try await language(other) != "es")
        }
    }

    @Test(arguments: ["xx", "en,es"])
    func unknownDictionaryIsRejected(_ language: String) async throws {
        let token = try await server.token()
        try await test { browser in
            let browser = browser.with(token: token)
            let reply = try await browser.send(.put, "/api/account/languages/\(language)")
            #expect(reply.status == .unprocessableContent)
            #expect(try await browser.send(.get, "/api/account").json(Card.self).languages == ["ja", "en", "pl"])
        }
    }

    @Test func lastDictionaryStays() async throws {
        let token = try await server.token()
        try await test { browser in
            let browser = browser.with(token: token)
            for (language, status) in [("ja", HTTPResponse.Status.noContent), ("pl", .noContent), ("en", .unprocessableContent)] {
                let reply = try await browser.send(.delete, "/api/account/languages/\(language)")
                #expect(reply.status == status)
            }
            #expect(try await browser.send(.get, "/api/account").json(Card.self).languages == ["en"])
        }
    }

    @Test func dictionaryMissingFromServerDoesNotBlockOthers() async throws {
        let id = try await server.account().id
        let all = ChosenDictionaries(store: server.accounts.store, available: ["ja", "en", "pl", "es", "de"])
        try all.add("es", to: id)
        let withoutSpanish = ChosenDictionaries(store: server.accounts.store, available: ["ja", "en", "pl", "de"])
        #expect(try withoutSpanish.languages(of: id) == ["ja", "en", "pl"])
        for language in ["ja", "en", "pl"] { try all.remove(language, from: id) }
        #expect(try withoutSpanish.languages(of: id) == ["ja", "en", "pl"])
        try withoutSpanish.add("de", to: id)
        #expect(try withoutSpanish.languages(of: id) == ["ja", "en", "pl", "de"])
    }

    @Test func deletedAccountDisappearsWithWords() async throws {
        let (mine, other) = (try await server.token(), try await server.token())
        let account = try await server.account()
        let words = folder.url.appending(path: "\(ServerApplication.WORDS_FOLDER)/\(account.id)")
        try await test { browser in
            let browser = browser.with(token: mine)
            #expect(try await browser.send(.post, "/api/words", Word(language: "en", headword: "go")).status == .ok)
            #expect(FileManager.default.fileExists(atPath: words.path))
            let wrong = try await browser.send(.post, "/api/account/deletion", ["password": TEST_ACCOUNT.WRONG_PASSWORD])
            #expect(wrong.status == .forbidden && FileManager.default.fileExists(atPath: words.path))
            let right = try await browser.send(.post, "/api/account/deletion", ["password": TEST_ACCOUNT.PASSWORD])
            #expect(right.status == .noContent && !FileManager.default.fileExists(atPath: words.path))
            for token in [mine, other] { #expect(try await status(browser.with(token: token)) == .unauthorized) }
            #expect(try await signIn(browser).status == .forbidden)
        }
        await #expect(throws: (any Error).self) { try await server.stores.store(of: account.id) }
        #expect(!FileManager.default.fileExists(atPath: words.path))
    }

    @Test func wordsCanBeDownloaded() async throws {
        let token = try await server.token()
        try await test { browser in
            let browser = browser.with(token: token)
            let word = Word(
                language: "ja", headword: "犬", reading: "いぬ", partOfSpeech: "rzeczownik",
                meaning: "pies; \"piesek\"\u{301}\nwilk", sentence: "犬がいる。", isLearned: true,
                createdAt: Date(timeIntervalSince1970: 1_798_110_000))
            _ = try await server.stores.store(of: server.account().id).add(word)
            let reply = try await browser.send(.get, "/api/account/words.csv")
            #expect(reply.headers[.contentDisposition]?.contains("slowka.csv") == true)
            let text = String(buffer: reply.body)
            let header = #""Słowo";"Czytanie";"Znaczenie";"Zdanie";"Część mowy";"Język";"Umiem";"Dodano""#
            let row = "\"犬\";\"いぬ\";\"pies; \"\"piesek\"\"\u{301}\nwilk\";\"犬がいる。\";\"rzeczownik\";\"ja\";\"tak\";\"2026-12-24\""
            #expect(text == "\u{FEFF}\(header)\r\n\(row)\r\n")
        }
    }
}
