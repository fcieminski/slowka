import Foundation
import HTTPTypes
import HummingbirdTesting
import NIOCore
import Testing

@testable import SlowkaServer

@Suite struct ProtectionTests {
    let folder = TestFolder()

    private func test(
        website: Website?, _ work: @escaping @Sendable (ServerApplication, TestBrowser) async throws -> Void
    ) async throws {
        let server = try ServerApplication.forTests(in: folder, website: website)
        try await server.application().test(.router) { try await work(server, TestBrowser(client: $0)) }
    }

    private func signIn(
        _ browser: TestBrowser, email: String = TEST_ACCOUNT.EMAIL, password: String = TEST_ACCOUNT.PASSWORD
    ) async throws -> HTTPResponse.Status {
        try await browser.send(.post, "/api/session", ["email": email, "password": password]).status
    }

    @Test func attemptsRunOutOnlyForOneSourceAndReturnLater() async throws {
        let limit = AttemptLimit<String>(AttemptRule(maxAttempts: 3, windowInSeconds: 60, refusal: ""))
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        for second in 0..<3 { try await limit.start("ala", now: now.addingTimeInterval(Double(second))) }
        await #expect(throws: (any Error).self) { try await limit.start("ala", now: now) }
        try await limit.start("ola", now: now)
        await #expect(throws: (any Error).self) { try await limit.start("ala", now: now.addingTimeInterval(59)) }
        try await limit.start("ala", now: now.addingTimeInterval(60))
    }

    @Test func addressesAreForgottenWithoutNewAttempts() async throws {
        let limit = AttemptLimit<String>(AttemptRule(maxAttempts: 1, windowInSeconds: 0.05, refusal: ""))
        try await limit.start("ala", now: Date())
        #expect(await limit.counts.count == 1)
        for _ in 0..<1000 where await !limit.counts.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        #expect(await limit.counts.isEmpty)
    }

    @Test func strangerGuessingPasswordDoesNotLockOwnerOut() async throws {
        try await test(website: TEST_WEBSITE.website()) { server, browser in
            _ = try await server.account()
            let stranger = browser.from("192.0.2.1")
            for _ in 0..<ATTEMPT_RULES.PASSWORDS_FROM_ADDRESS.maxAttempts {
                #expect(try await signIn(stranger, password: TEST_ACCOUNT.WRONG_PASSWORD) == .forbidden)
            }
            #expect(try await signIn(stranger) == .tooManyRequests)
            #expect(try await signIn(browser.from("192.0.2.2")) == .noContent)
        }
    }

    @Test func guessingFromManyAddressesIsStopped() async throws {
        try await test(website: TEST_WEBSITE.website()) { server, browser in
            _ = try await server.account()
            for number in 0..<ATTEMPT_RULES.PASSWORDS_FOR_ACCOUNT.maxAttempts {
                let guess = try await signIn(browser.from("192.0.2.\(number)"), password: TEST_ACCOUNT.WRONG_PASSWORD)
                #expect(guess == .forbidden)
            }
            #expect(try await signIn(browser.from("192.0.2.200")) == .tooManyRequests)
        }
    }

    @Test func ownerUnderAttackSignsInAfterSettingNewPassword() async throws {
        try await test(website: TEST_WEBSITE.website()) { server, browser in
            _ = try await server.account()
            for number in 0..<ATTEMPT_RULES.PASSWORDS_FOR_ACCOUNT.maxAttempts {
                _ = try await signIn(browser.from("192.0.2.\(number)"), password: TEST_ACCOUNT.WRONG_PASSWORD)
            }
            let code = try server.accounts.store.createCode(for: #require(Email(TEST_ACCOUNT.EMAIL))).text
            let body = ["email": TEST_ACCOUNT.EMAIL, "code": code, "password": TEST_ACCOUNT.NEW_PASSWORD]
            #expect(try await browser.from("192.0.2.200").send(.put, "/api/password", body).status == .noContent)
            #expect(try await signIn(browser.from("192.0.2.201"), password: TEST_ACCOUNT.NEW_PASSWORD) == .noContent)
        }
    }

    @Test func settingOwnPasswordDoesNotBuyMoreGuesses() async throws {
        try await test(website: TEST_WEBSITE.website()) { server, browser in
            _ = try await server.account()
            let stranger = browser.from("192.0.2.1")
            for _ in 0..<ATTEMPT_RULES.PASSWORDS_FROM_ADDRESS.maxAttempts {
                #expect(try await signIn(stranger, password: TEST_ACCOUNT.WRONG_PASSWORD) == .forbidden)
            }
            let code = try server.accounts.store.createCode(for: #require(Email(TEST_ACCOUNT.OTHER_EMAIL))).text
            let body = ["email": TEST_ACCOUNT.OTHER_EMAIL, "code": code, "password": TEST_ACCOUNT.NEW_PASSWORD]
            #expect(try await stranger.send(.put, "/api/password", body).status == .noContent)
            #expect(try await signIn(stranger) == .tooManyRequests)
        }
    }

    @Test func rightPasswordForgivesMistakes() async throws {
        try await test(website: TEST_WEBSITE.website()) { server, browser in
            _ = try await server.account()
            for round in 1...2 {
                for number in 1..<ATTEMPT_RULES.PASSWORDS_FOR_ACCOUNT.maxAttempts {
                    _ = try await signIn(browser.from("192.0.\(round).\(number)"), password: TEST_ACCOUNT.WRONG_PASSWORD)
                }
                #expect(try await signIn(browser.from("192.0.\(round).200")) == .noContent)
            }
        }
    }

    @Test func signingInToOwnAccountDoesNotBuyMoreGuesses() async throws {
        try await test(website: TEST_WEBSITE.website()) { server, browser in
            _ = try await server.account()
            let stranger = browser.from("192.0.2.1")
            for _ in 0..<ATTEMPT_RULES.PASSWORDS_FROM_ADDRESS.maxAttempts {
                #expect(try await signIn(stranger) == .noContent)
                #expect(try await signIn(stranger, email: TEST_ACCOUNT.OTHER_EMAIL) == .forbidden)
            }
            #expect(try await signIn(stranger) == .tooManyRequests)
        }
    }

    @Test(arguments: [true, false]) func addressFromHeaderIsTrustedOnlyBehindProxy(_ isBehindProxy: Bool) async throws {
        try await test(website: isBehindProxy ? TEST_WEBSITE.website() : nil) { _, browser in
            var statuses: [HTTPResponse.Status] = []
            for number in 0...ATTEMPT_RULES.PASSWORDS_FROM_ADDRESS.maxAttempts {
                let email = "ala\(number)@example.com"
                statuses.append(try await signIn(browser.from("192.0.2.\(number)"), email: email))
            }
            #expect(statuses.last == (isBehindProxy ? .forbidden : .tooManyRequests))
        }
    }

    @Test func madeUpForwardedAddressDoesNotBuyMoreGuesses() async throws {
        try await test(website: TEST_WEBSITE.website()) { _, browser in
            var statuses: [HTTPResponse.Status] = []
            for number in 0...ATTEMPT_RULES.PASSWORDS_FROM_ADDRESS.maxAttempts {
                var stranger = browser.from("192.0.2.1")
                stranger.forwardedAddress = "198.51.100.\(number)"
                statuses.append(try await signIn(stranger, email: "ala\(number)@example.com"))
            }
            #expect(statuses.last == .tooManyRequests)
        }
    }

    @Test func floodFromOneAddressIsStopped() async throws {
        try await test(website: TEST_WEBSITE.website()) { _, browser async throws in
            for _ in 0..<ATTEMPT_RULES.REQUESTS_FROM_ADDRESS.maxAttempts {
                #expect(try await browser.from("192.0.2.1").send(.get, "/api/site").status == .ok)
            }
            #expect(try await browser.from("192.0.2.1").send(.get, "/api/site").status == .tooManyRequests)
            #expect(try await browser.from("192.0.2.2").send(.get, "/api/site").status == .ok)
        }
    }

    @Test(arguments: [
        ("192.0.2.1", "192.0.2.1", true), ("192.0.2.1", "192.0.2.2", false),
        ("2001:db8:1:2::1", "2001:db8:1:ff::9", true), ("2001:db8:1:2::1", "2001:db8:1:102::1", false),
        ("::ffff:192.0.2.1", "192.0.2.1", true), ("::FFFF:c000:201", "192.0.2.1", true),
        ("::ffff:192.0.2.1", "::ffff:192.0.2.2", false), ("::1", "::ffff:192.0.2.1", false),
    ]) func addressesFromOneNetworkCountTogether(_ first: String, _ second: String, _ isSame: Bool) throws {
        let addresses = try [first, second].map { try #require(ClientAddress(text: $0)) }
        #expect((addresses[0] == addresses[1]) == isSame)
    }

    @Test(arguments: ["", "unknown", "192.0.2.2, 192.0.2.1"]) func unreadableAddressIsIgnored(_ address: String) {
        #expect(ClientAddress(text: address) == nil)
    }
}
