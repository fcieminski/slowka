extension AccountStore {
    public func createCodeReturningMessage(for email: Email) throws -> String {
        let code = try createCode(for: email)
        return """
            \(code.isNewAccount ? MANAGEMENT_TEXTS.NEW_ACCOUNT : MANAGEMENT_TEXTS.KNOWN_ACCOUNT): \(email.text)
            \(code.text)  \(MANAGEMENT_TEXTS.CODE_WORKS_ONCE_UNTIL) \(code.expiresAt.formatted(EntryCode.EXPIRY)).
            \(MANAGEMENT_TEXTS.HOW_TO_USE_CODE)

            """
    }

    public func signOutReturningMessage(_ email: Email) throws -> String {
        guard try signOutEverywhere(email) else { throw UnknownAccountError(email: email) }
        return "\(MANAGEMENT_TEXTS.SIGNED_OUT): \(email.text)\n"
    }
}
