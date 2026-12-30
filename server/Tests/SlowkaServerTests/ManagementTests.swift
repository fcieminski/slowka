import Foundation
import HTTPTypes
import Hummingbird
import HummingbirdTesting
import Testing
import WordModel
import WordStore

@testable import SlowkaServer

@Suite struct ManagementTests {
    static let KEY = "0123456789abcdef"
    static let SETTINGS_WITH_KEY = TEST_WEBSITE.SETTINGS_WITHOUT_MAIL.merging([
        SETTINGS.MANAGEMENT_KEY_HASH: Secret.hash(KEY)
    ]) { $1 }

    let folder = TestFolder()
    let restored = TestFolder()

    private func test(
        settings: [String: String] = SETTINGS_WITH_KEY, key: String? = KEY,
        _ work: @escaping @Sendable (ServerApplication, TestBrowser) async throws -> Void
    ) async throws {
        let server = try ServerApplication.forTests(in: folder, website: Website(environment: settings))
        try await server.application().test(.router) { client in
            try await work(server, TestBrowser(client: client, authorization: key.map { MANAGEMENT.KEY_PREFIX + $0 }))
        }
    }

    private func text(_ reply: TestResponse) -> String { String(buffer: reply.body) }

    @Test func ownerCreatesCodeThatOpensAccount() async throws {
        try await test { server, browser in
            let reply = try await browser.sendForm("/api/management/code", "email=ala%2Bkurs%40example.com")
            #expect(reply.status == .ok && text(reply).contains("ala+kurs@example.com"))
            let code = try #require(text(reply).firstMatch(of: /[A-Z0-9]{5}-[A-Z0-9]{5}/)).output
            let body = ["email": "ala+kurs@example.com", "code": String(code), "password": TEST_ACCOUNT.PASSWORD]
            #expect(try await browser.send(.put, "/api/password", body).status == .noContent)
        }
    }

    @Test func ownerSignsPersonOutEverywhere() async throws {
        try await test { server, browser in
            let token = try await server.token()
            let reply = try await browser.sendForm("/api/management/sign-out", "email=\(TEST_ACCOUNT.EMAIL)")
            #expect(reply.status == .ok && text(reply).contains(TEST_ACCOUNT.EMAIL))
            #expect(try server.accounts.store.session(token: token) == nil)
            let unknown = try await browser.sendForm("/api/management/sign-out", "email=\(TEST_ACCOUNT.OTHER_EMAIL)")
            #expect(unknown.status == .notFound && text(unknown).contains(TEST_ACCOUNT.OTHER_EMAIL))
        }
    }

    @Test func wrongEmailGetsClearAnswer() async throws {
        try await test { _, browser in
            let wrong = try await browser.sendForm("/api/management/code", "email=ala")
            let missing = try await browser.sendForm("/api/management/code", "")
            #expect(wrong.status == .unprocessableContent && missing.status == .badRequest)
        }
    }

    @Test func ownerDownloadsCopyOfEverything() async throws {
        try await test { server, browser in
            let account = try await server.account()
            let sentence = String((0..<3_000_000).map { _ in "abcdefghijklmnopqrstuvwxyz0123456789".randomElement()! })
            let word = Word(language: LANGUAGE_CODES.ENGLISH, headword: "bicycle", sentence: sentence)
            _ = try await server.stores.change(account.id) { try $0.add(word) }
            let files = try FileManager.default.contentsOfDirectory(atPath: folder.url.path).sorted()

            let reply = try await browser.send(.get, "/api/management/backup")
            #expect(reply.status == .ok && reply.headers[.contentLength] == String(reply.body.readableBytes))
            #expect(reply.body.readableBytes > MANAGEMENT.ARCHIVE_PART_IN_BYTES)
            #expect(try FileManager.default.contentsOfDirectory(atPath: folder.url.path).sorted() == files)

            try restored.unpack(Data(reply.body.readableBytesView))
            let copy = try ServerApplication.forTests(in: restored)
            #expect(try copy.accounts.store.account(email: account.email)?.id == account.id)
            #expect(try await copy.stores.store(of: account.id).words().map(\.sentence) == [sentence])
        }
    }

    @Test func ownerLearnsWhyCopyFailed() async throws {
        try await test { server, browser in
            let account = try await server.account()
            let words = folder.url.appending(path: "\(ServerApplication.WORDS_FOLDER)/\(account.id)")
            try FileManager.default.createDirectory(at: words, withIntermediateDirectories: true)
            try Data("damaged".utf8).write(to: WordStore.file(in: words))

            let reply = try await browser.send(.get, "/api/management/backup")
            #expect(reply.status == .internalServerError && text(reply).contains(account.id))
        }
    }

    @Test func serverWithoutAccountsHasNothingToCopy() async throws {
        try await test { _, browser in
            #expect(try await browser.send(.get, "/api/management/backup").status == .conflict)
            let files = try FileManager.default.contentsOfDirectory(atPath: folder.url.path)
            #expect(files.allSatisfy { $0.hasPrefix(AccountStore.FILES.DATABASE) })
        }
    }

    @Test(arguments: [nil, "", "0123456789abcdee", Secret.hash(KEY)]) func strangerCannotManage(_ key: String?) async throws {
        try await test(key: key) { server, browser in
            let token = try await server.token()
            for browser in [browser, browser.with(token: token)] {
                #expect(try await browser.send(.get, "/api/management/backup").status == .forbidden)
                for path in ["/api/management/code", "/api/management/sign-out"] {
                    #expect(try await browser.sendForm(path, "email=\(TEST_ACCOUNT.EMAIL)").status == .forbidden)
                }
            }
            #expect(try server.accounts.store.session(token: token) != nil)
        }
    }

    @Test(arguments: [nil, ""]) func hashOfEmptyKeyOpensNothing(_ key: String?) async throws {
        let settings = Self.SETTINGS_WITH_KEY.merging([SETTINGS.MANAGEMENT_KEY_HASH: Secret.hash("")]) { $1 }
        try await test(settings: settings, key: key) { server, browser in
            _ = try await server.account()
            let reply = try await browser.send(.get, "/api/management/backup")
            #expect(reply.status == .forbidden)
        }
    }

    @Test(arguments: [[:], TEST_WEBSITE.SETTINGS_WITHOUT_MAIL])
    func serverWithoutKeyCannotBeManaged(_ settings: [String: String]) async throws {
        for key in [nil, "", Self.KEY] {
            try await test(settings: settings, key: key) { server, browser in
                _ = try await server.account()
                #expect(try await browser.send(.get, "/api/management/backup").status == .notFound)
                let form = try await browser.sendForm("/api/management/code", "email=\(TEST_ACCOUNT.EMAIL)")
                #expect(form.status == .notFound)
            }
        }
    }
}
