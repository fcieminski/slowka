import Hummingbird

extension Email {
    init(typed: String) throws {
        guard let email = Email(typed) else { throw HTTPError(.unprocessableContent, message: MESSAGES.WRONG_EMAIL) }
        self = email
    }
}
