import Foundation

@testable import SlowkaServer

enum TEST_ACCOUNT {
    static let EMAIL = "ala@example.com"
    static let OTHER_EMAIL = "ola@example.com"
    static let PASSWORD = "zielony rower"
    static let NEW_PASSWORD = "czerwony tramwaj"
    static let WRONG_PASSWORD = "zielony tramwaj"
    static let DEVICE = "iPhone"
}

extension ServerApplication {
    static func forTests(
        in folder: TestFolder, website: Website? = nil, mailer: any Mailer = TestMailer()
    ) throws -> ServerApplication {
        try ServerApplication(
            dataFolder: folder.url, lexicon: TestDictionaries.LEXICON.get(), website: website,
            hasher: PasswordHasher(rounds: 2)
        ) { _ in mailer }
    }

    func account(_ text: String = TEST_ACCOUNT.EMAIL) async throws -> Account {
        let email = Email(text)!
        if let account = try accounts.store.account(email: email) { return account }
        let code = try accounts.store.createCode(for: email).text
        return try accounts.store.setPassword(
            await accounts.hasher.hash(TEST_ACCOUNT.PASSWORD), for: email, code: code, now: Date())!
    }

    func token(of email: String = TEST_ACCOUNT.EMAIL, device: String = TEST_ACCOUNT.DEVICE) async throws -> String {
        try accounts.store.addSession(for: await account(email), device: device, now: Date())!
    }
}
