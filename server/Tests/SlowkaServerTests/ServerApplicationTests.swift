import Foundation
import HTTPTypes
import Hummingbird
import HummingbirdTesting
import Testing
import WordModel
import WordStore

@testable import SlowkaServer

@Suite struct ServerApplicationTests {
    struct Card: Decodable {
        let word: Word
        let otherEntries: [Word]
    }
    struct Piece: Decodable {
        let text: String
        let start: Int
        let length: Int
    }
    struct Choice: Decodable {
        let text: String
        let pieces: [Piece]
    }
    struct Lookup: Decodable {
        let card: Card?
        let choice: Choice?
    }
    struct Place: Encodable {
        let text: String
        let start: Int
        let length: Int
    }
    struct Added: Decodable {
        let word: Word
        let isNew: Bool
        let gainedSentence: Bool
    }

    let folder = TestFolder()
    let server: ServerApplication

    init() throws { server = try .forTests(in: folder) }

    private func test(_ work: @escaping @Sendable (any TestClientProtocol) async throws -> Void) async throws {
        try await server.application().test(.router) { try await work($0) }
    }

    private func signIn(
        _ client: any TestClientProtocol, _ email: String = TEST_ACCOUNT.EMAIL
    ) async throws -> TestBrowser {
        TestBrowser(client: client).with(token: try await server.token(of: email))
    }

    private func wordsFolder() async throws -> URL {
        folder.url.appending(path: "\(ServerApplication.WORDS_FOLDER)/\(try await server.account().id)")
    }

    private func add(_ text: String, _ browser: TestBrowser) async throws -> Word {
        let found: Lookup = try await browser.send(.post, "/api/lookup", ["text": text]).json()
        return try await browser.send(.post, "/api/words", try #require(found.card).word).json(Added.self).word
    }

    @Test(arguments: [
        (HTTPRequest.Method.get, "/api/words"), (.post, "/api/words"), (.post, "/api/lookup"), (.post, "/api/lookup/word"),
        (.post, "/api/lookup/card"), (.post, "/api/capture"), (.post, "/api/capture/word"), (.post, "/api/sync"),
        (.get, "/api/words/5B7C6C0E-7A4B-4E0C-9C4B-0B6C1D2E3F40"),
        (.delete, "/api/words/5B7C6C0E-7A4B-4E0C-9C4B-0B6C1D2E3F40"), (.get, "/api/account"),
        (.put, "/api/account/password"), (.post, "/api/account/deletion"), (.get, "/api/account/words.csv"),
        (.delete, "/api/account/devices/5B7C6C0E-7A4B-4E0C-9C4B-0B6C1D2E3F40"),
    ]) func strangerSeesNothing(_ method: HTTPRequest.Method, _ path: String) async throws {
        try await test { client in
            for cookie in [nil, "\(SESSION_COOKIE.NAME)=made-up"] {
                let reply = try await TestBrowser(client: client, cookie: cookie).send(method, path)
                #expect(reply.status == .unauthorized)
            }
        }
    }

    @Test func cookieIsHiddenFromScriptsAndOtherSites() async throws {
        try await test { client in
            _ = try await server.account()
            let body = ["email": TEST_ACCOUNT.EMAIL, "password": TEST_ACCOUNT.PASSWORD]
            let reply = try await TestBrowser(client: client).send(.post, "/api/session", body)
            let cookie = try #require(reply.headers[.setCookie])
            #expect(cookie.contains("HttpOnly") && cookie.contains("SameSite=Strict") && !cookie.contains("Secure"))
            #expect(cookie.contains("Max-Age=34560000"))
        }
    }

    @Test(arguments: ["http://localhost:4173", "http://example.com", "http://evil-localhost", "null", nil])
    func requestFromOtherSiteIsRejected(_ origin: String?) async throws {
        try await test { client in
            var browser = try await signIn(client)
            browser.origin = origin
            #expect(try await browser.send(.post, "/api/lookup", ["text": "犬"]).status == .forbidden)
            #expect(try await browser.send(.delete, "/api/session").status == .forbidden)
        }
    }

    @Test func wordCanBeAddedChangedLearnedAndDeleted() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let word = try await add("借りる", browser)
            let path = "/api/words/\(word.id)"

            let edit = ["meaning": "pożyczać od kogoś", "meaningSource": "user"]
            let changed: Card = try await browser.send(.patch, path, edit).json()
            #expect(changed.word.meaning == "pożyczać od kogoś")
            #expect(changed.word.id == word.id && changed.word.createdAt == word.createdAt)

            #expect(try await browser.send(.put, path + "/learned", ["isLearned": true]).status == .noContent)
            let learned: [Word] = try await browser.send(.get, "/api/words").json()
            #expect(learned.map(\.isLearned) == [true])

            #expect(try await browser.send(.delete, path).status == .noContent)
            #expect(try await browser.send(.get, "/api/words").json([Word].self).isEmpty)
            #expect(try await browser.send(.patch, path, edit).status == .notFound)
            #expect(try await browser.send(.delete, path).status == .notFound)
        }
    }

    @Test func changingOneFieldKeepsNewerChangesInOthers() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let path = "/api/words/\(try await add("犬", browser).id)"
            _ = try await browser.send(.patch, path, ["meaning": "piesek"])
            let changed: Card = try await browser.send(.patch, path, ["sentence": "犬がいる。"]).json()
            #expect(changed.word.meaning == "piesek" && changed.word.sentence == "犬がいる。")
        }
    }

    @Test func emptyFormBecomesHeadword() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let path = "/api/words/\(try await add("犬", browser).id)"
            let changed: Card = try await browser.send(.patch, path, ["surface": ""]).json()
            #expect(changed.word.surface == "犬")
        }
    }

    @Test func parallelChangesOfOneWordAreAllKept() async throws {
        try await test { client in
            let browser = try await signIn(client)
            for number in 0..<20 {
                let new = Word(language: "ja", headword: "犬\(number)")
                let added: Added = try await browser.send(.post, "/api/words", new).json()
                let path = "/api/words/\(added.word.id)"
                async let meaning = browser.send(.patch, path, ["meaning": "piesek"])
                async let learned = browser.send(.put, path + "/learned", ["isLearned": true])
                async let sentence = browser.send(.patch, path, ["sentence": "犬がいる。"])
                _ = try await (meaning, learned, sentence)
            }
            let words: [Word] = try await browser.send(.get, "/api/words").json()
            #expect(words.count == 20)
            #expect(words.allSatisfy { $0.meaning == "piesek" && $0.isLearned && $0.sentence == "犬がいる。" })
        }
    }

    @Test func wordClickedInSentenceIsSavedWithIt() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let known = try await add("借りる", browser)
            let found: Lookup = try await browser.send(.post, "/api/lookup", ["text": "昨日、本を借りました。"]).json()
            let choice = try #require(found.choice)
            let piece = try #require(choice.pieces.first { $0.text == "借りました" })
            let place = Place(text: choice.text, start: piece.start, length: piece.length)
            let clicked: Card = try await browser.send(.post, "/api/lookup/word", place).json()
            let card: Card = try await browser.send(.post, "/api/lookup/card", clicked.word).json()
            #expect(card.word.headword == "借りる" && card.word.sentence == choice.text)

            let added: Added = try await browser.send(.post, "/api/words", card.word).json()
            #expect(!added.isNew && added.gainedSentence && added.word.id == known.id)
            #expect(added.word.sentence == choice.text && added.word.surface == "借りました")
        }
    }

    @Test(arguments: [
        ("headword", 201), ("reading", 201), ("surface", 201), ("partOfSpeech", 201), ("sentence", 601), ("meaning", 5001),
    ]) func tooLongTextIsRejected(_ field: String, _ length: Int) async throws {
        try await test { client in
            let browser = try await signIn(client)
            let path = "/api/words/\(try await add("犬", browser).id)"
            let long = String(repeating: "漢", count: length)
            #expect(try await browser.send(.patch, path, [field: long]).status == .unprocessableContent)
            #expect(try await browser.send(.patch, path, [field: String(long.dropLast())]).status == .ok)
            let new = ["language": "ja", "headword": "犬"].merging([field: long]) { $1 }
            for path in ["/api/words", "/api/lookup/card"] {
                #expect(try await browser.send(.post, path, new).status == .unprocessableContent)
            }
        }
    }

    @Test func tooLongTextAroundClickedWordIsRejected() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let place = Place(text: String(repeating: "犬", count: 601), start: 0, length: 1)
            #expect(try await browser.send(.post, "/api/lookup/word", place).status == .unprocessableContent)
        }
    }

    @Test(.timeLimit(.minutes(1))) func textHiddenInOneCharacterIsRejected() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let path = "/api/words/\(try await add("犬", browser).id)"
            let long = "龘か" + String(repeating: "\u{200D}", count: WORD_LIMITS.SENTENCE * WORD_LIMITS.CODE_POINTS_PER_CHARACTER)
            #expect(long.count == 2)
            let card = ["language": "ja", "headword": "犬", "sentence": long]
            let place = Place(text: long, start: 0, length: 1)
            #expect(try await browser.send(.patch, path, ["sentence": long]).status == .unprocessableContent)
            #expect(try await browser.send(.post, "/api/words", card).status == .unprocessableContent)
            #expect(try await browser.send(.post, "/api/lookup/card", card).status == .unprocessableContent)
            #expect(try await browser.send(.post, "/api/lookup/word", place).status == .unprocessableContent)
            #expect(try await browser.send(.post, "/api/lookup", ["text": long]).status == .unprocessableContent)
        }
    }

    @Test func zeroCharacterDoesNotStopServer() async throws {
        try await test { client in
            let browser = try await signIn(client)
            for word in ["A", "ไทย"] {
                let text = Array(repeating: word, count: 5).joined(separator: "\0")
                let place = Place(text: text, start: 0, length: word.utf16.count + 1)
                #expect(try await browser.send(.post, "/api/lookup/word", place).status == .ok)
                let typed = ["language": "en", "headword": "\(word)\0", "surface": "\(word)\0", "sentence": text]
                let card: Card = try await browser.send(.post, "/api/lookup/card", typed).json()
                #expect(card.word.headword == word)
                #expect(card.word.sentence == String(repeating: word, count: 5))
            }
        }
    }

    @Test(arguments: [HTTPField.Name.cookie, .userAgent, .ifRange]) func hugeHeaderIsRejected(_ name: HTTPField.Name) async throws
    {
        try await test { client in
            for (size, isAccepted) in [
                (REQUEST_LIMITS.MAX_HEADERS_IN_BYTES / 2, true), (REQUEST_LIMITS.MAX_HEADERS_IN_BYTES, false),
            ] {
                let headers: HTTPFields = [name: String(repeating: "a", count: size)]
                let status = try await client.execute(uri: "/api/site", method: .get, headers: headers) { $0.status }
                #expect(status == (isAccepted ? .ok : .requestHeaderFieldsTooLarge))
            }
        }
    }

    @Test func visitorCannotSendMuchText() async throws {
        try await test { client in
            let password = String(repeating: "a", count: REQUEST_LIMITS.MAX_VISITOR_BODY_IN_BYTES)
            let body = ["email": TEST_ACCOUNT.EMAIL, "password": password]
            let reply = try await TestBrowser(client: client).send(.post, "/api/session", body)
            #expect(reply.status == .contentTooLarge)
        }
    }

    @Test func textWithAccentsAsSeparateMarksIsNotTooLong() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let text = String(repeating: "学校で友だちと本を読んだり、ご飯を食べたりしました。", count: 22).decomposedStringWithCanonicalMapping
            #expect(text.unicodeScalars.count > WORD_LIMITS.SENTENCE)
            #expect(try await browser.send(.post, "/api/lookup", ["text": text]).status == .ok)
        }
    }

    @Test(arguments: ["headword", "reading", "surface", "partOfSpeech", "sentence", "meaning"])
    func pileOfMarksIsCut(_ field: String) async throws {
        try await test { client in
            let browser = try await signIn(client)
            let path = "/api/words/\(try await add("犬", browser).id)"
            let marks = String(repeating: "\u{301}", count: WORD_LIMITS.MARKS_ON_LETTER)
            let card: Card = try await browser.send(.patch, path, [field: "a\(marks)\u{316}\u{301}b\(marks)"]).json()
            let saved = [
                card.word.headword, card.word.reading, card.word.surface, card.word.partOfSpeech, card.word.sentence,
                card.word.meaning,
            ]
            #expect(saved.contains { $0.unicodeScalars.elementsEqual("a\(marks)b\(marks)".unicodeScalars) })
        }
    }

    @Test(.timeLimit(.minutes(1))) func wordWithManyPossibleReadingsGetsQuickAnswer() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let word = Word(
                language: "ja", headword: String(repeating: "漢あ", count: 100), reading: String(repeating: "あ", count: 200),
                surface: "漢", sentence: String(repeating: "漢", count: 600))
            #expect(try await browser.send(.post, "/api/lookup/card", word).status == .ok)
        }
    }

    @Test func sameWordIsNotAddedTwice() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let word = try await add("犬", browser)
            let again: Added = try await browser.send(.post, "/api/words", word).json()
            #expect(!again.isNew && again.word.id == word.id)
            #expect(try await browser.send(.get, "/api/words").json([Word].self).count == 1)
        }
    }

    @Test func wordCannotBecomeAnotherSavedWord() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let dog = try await add("犬", browser)
            let cat = try await add("猫", browser)
            let reply = try await browser.send(.patch, "/api/words/\(cat.id)", dog)
            #expect(reply.status == .conflict)
            #expect(String(buffer: reply.body).contains("Masz już słowo"))
        }
    }

    @Test func accountsHaveSeparateLists() async throws {
        try await test { client in
            let ala = try await signIn(client)
            let ola = try await signIn(client, TEST_ACCOUNT.OTHER_EMAIL)
            let word = try await add("犬", ala)
            #expect(try await ola.send(.get, "/api/words").json([Word].self).isEmpty)
            #expect(try await ola.send(.get, "/api/words/\(word.id)").status == .notFound)
            #expect(try await ola.send(.delete, "/api/words/\(word.id)").status == .notFound)
            #expect(try await ala.send(.get, "/api/words").json([Word].self).count == 1)
        }
    }

    @Test func signingOutEndsSession() async throws {
        try await test { client in
            let browser = try await signIn(client)
            #expect(try await browser.send(.delete, "/api/session").status == .noContent)
            #expect(try await browser.send(.get, "/api/words").status == .unauthorized)
        }
    }

    @Test func wrongInputGetsClearAnswer() async throws {
        try await test { client in
            let browser = try await signIn(client)
            var word = Word(language: "ja", headword: " ")
            #expect(try await browser.send(.post, "/api/words", word).status == .unprocessableContent)
            word = Word(language: "xx", headword: "犬")
            #expect(try await browser.send(.post, "/api/words", word).status == .unprocessableContent)
            #expect(try await browser.send(.post, "/api/words", ["headword": "犬"]).status == .unprocessableContent)
            #expect(try await browser.send(.post, "/api/words", ["headword": 1]).status == .badRequest)
            #expect(try await browser.send(.get, "/api/words/1").status == .badRequest)
            #expect(try await browser.send(.post, "/api/lookup", ["text": "。。。"]).status == .unprocessableContent)
            let long = String(repeating: "犬", count: 601)
            #expect(try await browser.send(.post, "/api/lookup", ["text": long]).status == .unprocessableContent)
            let huge = String(repeating: "a", count: REQUEST_LIMITS.MAX_BODY_IN_BYTES)
            #expect(try await browser.send(.post, "/api/lookup", ["text": huge]).status == .contentTooLarge)
        }
    }

    @Test func fullListCanOnlyShrink() async throws {
        let sentence = String(repeating: "a", count: WORD_LIMITS.LIST_IN_BYTES)
        let store = try await server.stores.store(of: server.account().id)
        guard case .added(let big) = try store.add(Word(language: "en", headword: "big", sentence: sentence)) else { return }
        try await test { client in
            let browser = try await signIn(client)
            let new = Word(language: "en", headword: "go")
            #expect(try await browser.send(.post, "/api/words", new).status == .contentTooLarge)
            #expect(try await browser.send(.patch, "/api/words/\(big.id)", ["meaning": "x"]).status == .contentTooLarge)
            #expect(try await browser.send(.put, "/api/words/\(big.id)/learned", ["isLearned": true]).status == .noContent)
            #expect(try await browser.send(.delete, "/api/words/\(big.id)").status == .noContent)
            #expect(try await browser.send(.post, "/api/words", new).status == .ok)
        }
    }

    @Test func runningServerDeletesExpiredCodes() async throws {
        let store = server.accounts.store
        let email = try #require(Email(TEST_ACCOUNT.EMAIL))
        let code = try store.createCode(for: email, now: .distantPast).text
        let isKept = { try store.accepts(code: code, for: email, now: .distantPast) }
        #expect(try isKept())
        let running = Task { [server] in try await server.run(host: SERVER_DEFAULTS.HOST, port: 0) { _ in } }
        defer { running.cancel() }
        for _ in 0..<1000 where try isKept() { try await Task.sleep(for: .milliseconds(10)) }
        #expect(try !isKept())
    }

    @Test func savedWordHasBackupCopy() async throws {
        try await test { client in
            let browser = try await signIn(client)
            _ = try await add("犬", browser)
        }
        #expect(try WordStore.backups(in: await wordsFolder()).map(\.wordCount) == [1])
    }

    @Test func parallelChangesAreAllSavedAndCopied() async throws {
        try await test { client in
            let browser = try await signIn(client)
            let words = (0..<20).map { Word(language: "ja", headword: "犬\($0)") }
            try await withThrowingTaskGroup(of: HTTPResponse.Status.self) { group in
                for word in words { group.addTask { try await browser.send(.post, "/api/words", word).status } }
                for try await status in group { #expect(status == .ok) }
            }
            #expect(try await browser.send(.get, "/api/words").json([Word].self).count == words.count)
        }
        #expect(try WordStore.backups(in: await wordsFolder()).map(\.wordCount) == [20])
    }

    @Test func failedCopyDoesNotUndoSavedWord() async throws {
        let folder = try await wordsFolder()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data().write(to: folder.appending(path: "backups"))
        try await test { client in
            let browser = try await signIn(client)
            _ = try await add("犬", browser)
            #expect(try await browser.send(.get, "/api/words").json([Word].self).count == 1)
        }
    }

    @Test func damagedFileGetsClearAnswer() async throws {
        let folder = try await wordsFolder()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(repeating: 1, count: 5000).write(to: folder.appending(path: "slowka.sqlite"))
        try await test { client in
            let reply = try await signIn(client).send(.get, "/api/words")
            #expect(reply.status == .internalServerError)
            #expect(String(buffer: reply.body).contains(MESSAGES.FAILED))
        }
    }

    @Test(arguments: [
        ("127.0.0.1", ["127.0.0.1"]), ("192.168.1.20", ["127.0.0.1", "192.168.1.20"]), ("0.0.0.0", ["0.0.0.0"]),
    ])
    func everyAddressIsListenedToOnce(_ host: String, _ expected: [String]) {
        #expect(server.hosts(for: host) == expected)
    }

    @Test func websiteListensOnlyToGivenAddress() throws {
        let website = try ServerApplication.forTests(in: TestFolder(), website: TEST_WEBSITE.website())
        #expect(website.hosts(for: "192.168.1.20") == ["192.168.1.20"])
    }

    @Test func websiteAndDictionarySourcesAreOpenToEveryone() async throws {
        try await test { client in
            let stranger = TestBrowser(client: client)
            let page = try await stranger.send(.get, "/")
            #expect(page.status == .ok && page.headers[.contentType]?.hasPrefix("text/html") == true)
            #expect(page.headers[.contentSecurityPolicy]?.contains("default-src 'self'") == true)
            let script = try await stranger.send(.get, "/js/main.js")
            #expect(script.headers[.contentType]?.contains("javascript") == true)
            #expect(try await stranger.send(.get, "/api/sources").status == .ok)
            #expect(try await stranger.send(.get, "/privacy.html").status == .ok)
            #expect(try await stranger.send(.get, "/../Info.plist").status != .ok)
        }
    }
}
