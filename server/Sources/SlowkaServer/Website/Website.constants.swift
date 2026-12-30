enum SETTINGS {
    static let ADDRESS = "SLOWKA_ADDRESS"
    static let OPERATOR = "SLOWKA_OPERATOR"
    static let CONTACT = "SLOWKA_CONTACT"
    static let MAIL_SENDER = "SLOWKA_MAIL_SENDER"
    static let MAIL_KEY = "SLOWKA_MAIL_KEY"
    static let REGISTRATION = "SLOWKA_REGISTRATION"
    static let MANAGEMENT_KEY_HASH = "SLOWKA_MANAGEMENT_KEY_HASH"
    static let VERSION = "SLOWKA_VERSION"
    static let ABOUT_MAIL: Set<String> = [MAIL_SENDER, MAIL_KEY]
    static let ALL = ABOUT_MAIL.union([ADDRESS, OPERATOR, CONTACT, REGISTRATION, MANAGEMENT_KEY_HASH, VERSION])
}

enum REGISTRATION {
    static let OPEN = "open"
    static let INVITED = "invited"
    static let IS_OPEN = [OPEN: true, INVITED: false]
}

enum SETTING_EXAMPLES {
    static let ADDRESS = "https://slowka.example.pl"
    static let EMAIL = "ala@example.pl"
}
