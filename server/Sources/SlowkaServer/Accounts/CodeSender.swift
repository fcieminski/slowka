import Logging

struct CodeSender: Sendable {
    let store: AccountStore
    let website: Website
    let settings: MailSettings
    let mailer: any Mailer
    let logger: Logger
    private let limitFromAddress = AttemptLimit<ClientAddress>(ATTEMPT_RULES.CODES_FROM_ADDRESS)
    private let limitForEmail = AttemptLimit<Email>(ATTEMPT_RULES.CODES_FOR_EMAIL)

    func send(_ request: CodeRequest, from address: ClientAddress) async throws {
        let email = try Email(typed: request.email)
        try await limitFromAddress.start(address)
        try await limitForEmail.start(email)
        if settings.isRegistrationOpen { try await sendCode(to: email) } else { sendCodeToMember(email) }
    }

    private func sendCodeToMember(_ email: Email) {
        Task {
            do {
                if try store.account(email: email) != nil { try await sendCode(to: email) }
            } catch {
                logger.error("Nie udało się wysłać kodu: \(error)")
            }
        }
    }

    private func sendCode(to email: Email) async throws {
        let code = try store.unsavedCode(for: email)
        do {
            try await mailer.send(mail(with: code, to: email))
        } catch {
            if settings.isRegistrationOpen { await limitForEmail.takeBack(email) }
            throw error
        }
        try store.save(code, for: email)
    }

    private func mail(with code: EntryCode, to email: Email) -> Mail {
        let letter = code.isNewAccount ? MAIL_TEXTS.NEW_ACCOUNT : MAIL_TEXTS.NEW_PASSWORD
        return Mail(
            from: "\(MAIL_TEXTS.SENDER_NAME) <\(settings.sender.text)>", to: email.text, replyTo: website.contact.text,
            subject: letter.subject, text: letter.text(code.text, website.address))
    }
}
