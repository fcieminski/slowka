extension Website {
    public init?(environment: [String: String]) throws {
        let settings = environment.filter { SETTINGS.ALL.contains($0.key) && !$0.value.isEmpty }
        if settings.isEmpty { return nil }
        address = try Self.address(in: settings)
        operatorName = try Self.text(SETTINGS.OPERATOR, in: settings)
        contact = try Self.email(SETTINGS.CONTACT, in: settings)
        mail = try Self.mail(in: settings)
        managementKeyHash = settings[SETTINGS.MANAGEMENT_KEY_HASH]
        version = settings[SETTINGS.VERSION]
    }

    private static func mail(in settings: [String: String]) throws -> MailSettings? {
        let registration = settings[SETTINGS.REGISTRATION] ?? REGISTRATION.INVITED
        guard let isRegistrationOpen = REGISTRATION.IS_OPEN[registration] else {
            throw WrongSettingError(name: SETTINGS.REGISTRATION, example: REGISTRATION.INVITED)
        }
        let hasMail = !SETTINGS.ABOUT_MAIL.isDisjoint(with: settings.keys)
        guard hasMail || isRegistrationOpen else { return nil }
        return MailSettings(
            sender: try email(SETTINGS.MAIL_SENDER, in: settings), key: try text(SETTINGS.MAIL_KEY, in: settings),
            isRegistrationOpen: isRegistrationOpen)
    }

    private static func address(in settings: [String: String]) throws -> String {
        let text = try text(SETTINGS.ADDRESS, in: settings)
        guard text.wholeMatch(of: /https:\/\/[^\s\/?#@]+/) != nil else {
            throw WrongSettingError(name: SETTINGS.ADDRESS, example: SETTING_EXAMPLES.ADDRESS)
        }
        return text
    }

    private static func email(_ name: String, in settings: [String: String]) throws -> Email {
        guard let email = Email(try text(name, in: settings)) else {
            throw WrongSettingError(name: name, example: SETTING_EXAMPLES.EMAIL)
        }
        return email
    }

    private static func text(_ name: String, in settings: [String: String]) throws -> String {
        guard let text = settings[name] else { throw MissingSettingError(name: name) }
        return text
    }
}
