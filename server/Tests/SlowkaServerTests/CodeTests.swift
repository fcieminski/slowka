import Foundation
import HTTPTypes
import HummingbirdTesting
import Testing

@testable import SlowkaServer

@Suite struct CodeTests {
    struct Site: Decodable, Equatable {
        let operatorName: String?
        let contact: String?
        let sendsCodes: Bool
        let isRegistrationOpen: Bool
        let version: String?
    }

    let folder = TestFolder()
    let mailer = TestMailer()

    private func test(
        website: Website?, mailer: TestMailer? = nil,
        _ work: @escaping @Sendable (ServerApplication, TestBrowser) async throws -> Void
    ) async throws {
        let server = try ServerApplication.forTests(in: folder, website: website, mailer: mailer ?? self.mailer)
        try await server.application().test(.router) { try await work(server, TestBrowser(client: $0, address: "192.0.2.1")) }
    }

    private func askForCode(_ browser: TestBrowser, _ email: String = TEST_ACCOUNT.EMAIL) async throws -> TestResponse {
        try await browser.send(.post, "/api/code", ["email": email])
    }

    @Test func codeFromMailCreatesAccount() async throws {
        try await test(website: TEST_WEBSITE.website()) { [mailer] _, browser in
            #expect(try await askForCode(browser, " ALA@example.com ").status == .noContent)
            let mail = try #require(mailer.mails.first)
            #expect(mail.from == "Kotobako <\(TEST_WEBSITE.SENDER)>" && mail.to == TEST_ACCOUNT.EMAIL)
            #expect(mail.replyTo == TEST_WEBSITE.CONTACT && mail.subject == MAIL_TEXTS.NEW_ACCOUNT.subject)
            #expect(mail.text.contains(TEST_WEBSITE.ADDRESS))
            let body = ["email": TEST_ACCOUNT.EMAIL, "code": try #require(mail.code), "password": TEST_ACCOUNT.PASSWORD]
            let created = try await browser.send(.put, "/api/password", body)
            #expect(created.status == .noContent)
            #expect(created.headers[.setCookie]?.contains("Secure") == true)
            #expect(try await browser.with(created).send(.get, "/api/words").status == .ok)
        }
    }

    @Test(arguments: [REGISTRATION.OPEN, REGISTRATION.INVITED])
    func ownerOfAccountGetsCodeForNewPassword(_ registration: String) async throws {
        try await test(website: TEST_WEBSITE.website(registration: registration)) { [mailer] server, browser in
            _ = try await server.account()
            #expect(try await askForCode(browser).status == .noContent)
            let mail = try #require(await mailer.mails(count: 1).first)
            #expect(mail.subject == MAIL_TEXTS.NEW_PASSWORD.subject && mail.code != nil)
        }
    }

    @Test(arguments: [nil, UnsentMailError(details: "")])
    func strangerCannotLearnWhoHasAccount(_ failure: UnsentMailError?) async throws {
        let mailer = TestMailer(failure: failure)
        try await test(website: TEST_WEBSITE.website(registration: REGISTRATION.INVITED), mailer: mailer) { server, browser in
            _ = try await server.account()
            for number in 0...ATTEMPT_RULES.CODES_FOR_EMAIL.maxAttempts {
                let unknown = try await askForCode(browser, TEST_ACCOUNT.OTHER_EMAIL)
                let known = try await askForCode(browser)
                let isRefused = number == ATTEMPT_RULES.CODES_FOR_EMAIL.maxAttempts
                #expect(known.status == (isRefused ? .tooManyRequests : .noContent))
                #expect(known.status == unknown.status && known.body == unknown.body)
                if !isRefused { #expect(try await mailer.mails(count: number + 1).allSatisfy { $0.to == TEST_ACCOUNT.EMAIL }) }
            }
        }
    }

    @Test func invitationSurvivesRequestForCode() async throws {
        try await test(website: TEST_WEBSITE.website(registration: REGISTRATION.INVITED)) { server, browser in
            let invitation = try server.accounts.store.createCode(for: #require(Email(TEST_ACCOUNT.EMAIL))).text
            _ = try await askForCode(browser)
            let body = ["email": TEST_ACCOUNT.EMAIL, "code": invitation, "password": TEST_ACCOUNT.PASSWORD]
            #expect(try await browser.send(.put, "/api/password", body).status == .noContent)
        }
    }

    @Test func mailboxCannotBeFlooded() async throws {
        try await test(website: TEST_WEBSITE.website()) { [mailer] _, browser async throws in
            for number in 0..<ATTEMPT_RULES.CODES_FOR_EMAIL.maxAttempts {
                #expect(try await askForCode(browser.from("192.0.2.\(number)")).status == .noContent)
            }
            #expect(try await askForCode(browser.from("192.0.2.200")).status == .tooManyRequests)
            #expect(try await askForCode(browser, TEST_ACCOUNT.OTHER_EMAIL).status == .noContent)
            #expect(mailer.mails.count == ATTEMPT_RULES.CODES_FOR_EMAIL.maxAttempts + 1)
        }
    }

    @Test func oneNetworkCannotUseUpEveryMail() async throws {
        try await test(website: TEST_WEBSITE.website()) { [mailer] _, browser async throws in
            for number in 0..<ATTEMPT_RULES.CODES_FROM_ADDRESS.maxAttempts {
                #expect(try await askForCode(browser, "ala\(number)@example.com").status == .noContent)
            }
            #expect(try await askForCode(browser).status == .tooManyRequests)
            #expect(try await askForCode(browser.from("192.0.2.2")).status == .noContent)
            #expect(mailer.mails.count == ATTEMPT_RULES.CODES_FROM_ADDRESS.maxAttempts + 1)
        }
    }

    @Test func unsentMailIsReported() async throws {
        let failing = TestMailer(failure: UnsentMailError(details: "429 daily_quota_exceeded"))
        try await test(website: TEST_WEBSITE.website(), mailer: failing) { _, browser in
            let reply = try await askForCode(browser)
            #expect(reply.status == .badGateway && String(buffer: reply.body).contains(MESSAGES.CODE_NOT_SENT))
        }
    }

    @Test func unsentMailTakesNothingAway() async throws {
        let failing = TestMailer(failure: UnsentMailError(details: ""))
        try await test(website: TEST_WEBSITE.website(), mailer: failing) { server, browser async throws in
            let earlier = try server.accounts.store.createCode(for: #require(Email(TEST_ACCOUNT.EMAIL))).text
            for _ in 0...ATTEMPT_RULES.CODES_FOR_EMAIL.maxAttempts {
                #expect(try await askForCode(browser).status == .badGateway)
            }
            let body = ["email": TEST_ACCOUNT.EMAIL, "code": earlier, "password": TEST_ACCOUNT.PASSWORD]
            #expect(try await browser.send(.put, "/api/password", body).status == .noContent)
        }
    }

    @Test func wrongAddressIsRejected() async throws {
        try await test(website: TEST_WEBSITE.website()) { [mailer] _, browser async throws in
            #expect(try await askForCode(browser, "ola<ala@example.com>").status == .unprocessableContent)
            #expect(mailer.mails.isEmpty)
        }
    }

    @Test func websiteKnowsWhatServerCanDo() async throws {
        try await test(website: TEST_WEBSITE.website()) { _, browser in
            let site: Site = try await browser.send(.get, "/api/site").json()
            let expected = Site(
                operatorName: "Ala Nowak", contact: TEST_WEBSITE.CONTACT, sendsCodes: true, isRegistrationOpen: true,
                version: TEST_WEBSITE.VERSION)
            #expect(site == expected)
        }
    }

    @Test func homeServerSendsNothing() async throws {
        try await test(website: nil) { _, browser in
            let site: Site = try await browser.send(.get, "/api/site").json()
            #expect(site == Site(operatorName: nil, contact: nil, sendsCodes: false, isRegistrationOpen: false, version: nil))
            #expect(try await askForCode(browser).status == .notFound)
        }
    }
}
