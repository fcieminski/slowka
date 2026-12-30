import Testing

@testable import SlowkaServer

@Suite struct WebsiteTests {
    private func website(_ changes: [String: String] = [:]) throws -> Website? {
        try Website(environment: TEST_WEBSITE.SETTINGS_WITH_MAIL.merging(changes) { $1 })
    }

    @Test func homeServerNeedsNoSettings() throws {
        #expect(try Website(environment: ["PATH": "/bin", SETTINGS.ADDRESS: ""]) == nil)
    }

    @Test func websiteCanWorkWithoutMail() throws {
        let website = try #require(try Website(environment: TEST_WEBSITE.SETTINGS_WITHOUT_MAIL))
        #expect(website.address == TEST_WEBSITE.ADDRESS && website.mail == nil)
    }

    @Test func onlyOpenRegistrationNeedsMail() throws {
        let withoutMail = [SETTINGS.MAIL_SENDER: "", SETTINGS.MAIL_KEY: ""]
        let invited = try website(withoutMail.merging([SETTINGS.REGISTRATION: REGISTRATION.INVITED]) { $1 })
        #expect(try #require(invited).mail == nil)
        #expect(throws: MissingSettingError.self) {
            try website(withoutMail.merging([SETTINGS.REGISTRATION: REGISTRATION.OPEN]) { $1 })
        }
    }

    @Test func registrationIsClosedUntilOwnerOpensIt() throws {
        #expect(try website()?.mail?.isRegistrationOpen == false)
        #expect(try website([SETTINGS.REGISTRATION: "invited"])?.mail?.isRegistrationOpen == false)
        #expect(try website([SETTINGS.REGISTRATION: "open"])?.mail?.isRegistrationOpen == true)
        let error = #expect(throws: WrongSettingError.self) { try website([SETTINGS.REGISTRATION: "closed"]) }
        #expect(error?.example == "invited")
    }

    @Test(arguments: [
        SETTINGS.ADDRESS, SETTINGS.OPERATOR, SETTINGS.CONTACT, SETTINGS.MAIL_SENDER, SETTINGS.MAIL_KEY,
    ]) func missingSettingStopsServer(_ name: String) {
        let error = #expect(throws: MissingSettingError.self) { try website([name: ""]) }
        #expect(error?.name == name)
    }

    @Test(arguments: [
        "http://slowka.example.com", "slowka.example.com", "https://", "https://slowka.example.com/", "https://a@b.pl",
        "https://slowka.example.com/lista", "https://slowka.example.com?a=b",
    ]) func wrongAddressStopsServer(_ address: String) {
        #expect(throws: WrongSettingError.self) { try website([SETTINGS.ADDRESS: address]) }
    }

    @Test(arguments: [SETTINGS.CONTACT, SETTINGS.MAIL_SENDER]) func wrongEmailStopsServer(_ name: String) {
        #expect(throws: WrongSettingError.self) { try website([name: "Ala <ala@example.com>"]) }
    }
}
