import Foundation
import Testing

@testable import SlowkaServer

@Suite struct PasswordTests {
    let hasher = PasswordHasher(rounds: 2)

    @Test func onlyRightPasswordMatches() async throws {
        let saved = try await hasher.hash(TEST_ACCOUNT.PASSWORD)
        #expect(try await hasher.matches(TEST_ACCOUNT.PASSWORD, saved))
        #expect(try await !hasher.matches(TEST_ACCOUNT.PASSWORD + " ", saved))
        #expect(try await !hasher.matches("", saved))
        #expect(try await !hasher.matches(TEST_ACCOUNT.PASSWORD, nil))
    }

    @Test func samePasswordIsSavedDifferentlyEachTime() async throws {
        #expect(try await hasher.hash(TEST_ACCOUNT.PASSWORD) != hasher.hash(TEST_ACCOUNT.PASSWORD))
    }

    @Test func accentTypedAsSeparateMarkIsTheSame() async throws {
        let password = "żółta łódź"
        let saved = try await hasher.hash(password.precomposedStringWithCanonicalMapping)
        #expect(try await hasher.matches(password.decomposedStringWithCanonicalMapping, saved))
    }

    @Test func passwordSavedEarlierStillMatches() async throws {
        let hash = "ks3I+6l9R9FYyFniDHNXgR190Ddi24BsM1ehfUKXAKU="
        let saved = PasswordHash(salt: Data(0..<16), hash: try #require(Data(base64Encoded: hash)))
        #expect(try await PasswordHasher().matches(TEST_ACCOUNT.PASSWORD, saved))
    }

    @Test func unknownAddressIsCheckedAsSlowly() async throws {
        let time = try await ContinuousClock().measure { _ = try await PasswordHasher().matches(TEST_ACCOUNT.PASSWORD, nil) }
        #expect(time > .milliseconds(20))
    }

    @Test(arguments: [" Ala@Example.com ", "ala@example.com"]) func addressIsReadTheSameWay(_ typed: String) {
        #expect(Email(typed)?.text == TEST_ACCOUNT.EMAIL)
    }

    @Test(arguments: [
        "", "Ala", "ala@example", "ala@@example.com", "ala ma@example.com", "@example.com", "ala@example.com\u{0}1",
        "ola<ala@example.com>", "ola,ala@example.com", "\"ala\"@example.com",
    ])
    func wrongAddressIsRejected(_ typed: String) { #expect(Email(typed) == nil) }

    @Test func tooLongAddressIsRejected() {
        #expect(Email(String(repeating: "a", count: 250) + "@b.pl") == nil)
        #expect(Email("a" + String(repeating: "\u{301}", count: 250) + "@b.pl") == nil)
    }

    @Test func tooLongPasswordNeverMatches() async throws {
        let longest = String(repeating: "a", count: PasswordHasher.MAX_PASSWORD_IN_BYTES)
        #expect(try await hasher.matches(longest, hasher.hash(longest)))
        #expect(try await !hasher.matches(longest + "a", hasher.hash(longest + "a")))
    }

    @Test func codeIsReadWithoutSpacesAndForeignLetters() {
        #expect(Secret.codeHash(" abcde-23456 ż") == Secret.codeHash("ABCDE23456"))
    }

    @Test func hugeCodeIsReadQuickly() {
        let marks = String(repeating: "\u{301}", count: 15_000) + String(repeating: "\u{316}", count: 15_000)
        #expect(ContinuousClock().measure { _ = Secret.codeHash("A" + marks) } < .seconds(1))
    }
}
