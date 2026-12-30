@testable import SlowkaServer

enum TEST_WEBSITE {
    static let ADDRESS = "https://slowka.example.com"
    static let CONTACT = "kontakt@example.com"
    static let SENDER = "kody@example.com"
    static let VERSION = "0123abcd"
    static let SETTINGS_WITHOUT_MAIL = [
        SETTINGS.ADDRESS: ADDRESS, SETTINGS.OPERATOR: "Ala Nowak", SETTINGS.CONTACT: CONTACT, SETTINGS.VERSION: VERSION,
    ]
    static let SETTINGS_WITH_MAIL = SETTINGS_WITHOUT_MAIL.merging(
        [SETTINGS.MAIL_SENDER: SENDER, SETTINGS.MAIL_KEY: "key"], uniquingKeysWith: { $1 })

    static func website(registration: String = REGISTRATION.OPEN) throws -> Website {
        try Website(environment: SETTINGS_WITH_MAIL.merging([SETTINGS.REGISTRATION: registration]) { $1 })!
    }
}
