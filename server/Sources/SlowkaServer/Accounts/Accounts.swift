import Foundation
import Hummingbird

struct Accounts: Sendable {
    let store: AccountStore
    let hasher: PasswordHasher
    private let limitFromAddress = AttemptLimit<ClientAddress>(ATTEMPT_RULES.PASSWORDS_FROM_ADDRESS)
    private let limitForAccount = AttemptLimit<Email>(ATTEMPT_RULES.PASSWORDS_FOR_ACCOUNT)

    func signIn(_ request: SignInRequest, visitor: Visitor) async throws -> String {
        let email = try Email(typed: request.email)
        let account = try await verified(
            store.account(email: email), email: email, password: request.password, address: visitor.address,
            refusal: MESSAGES.WRONG_SIGN_IN)
        guard let token = try store.addSession(for: account, device: visitor.device) else {
            throw HTTPError(.forbidden, message: MESSAGES.WRONG_SIGN_IN)
        }
        return token
    }

    func setPassword(_ request: SetPasswordRequest, visitor: Visitor) async throws -> String {
        let email = try Email(typed: request.email)
        try Self.checkNewPassword(request.password)
        guard try store.accepts(code: request.code, for: email) else { throw Self.wrongCode }
        let password = try await hasher.hash(request.password)
        guard let account = try store.setPassword(password, for: email, code: request.code),
            let token = try store.addSession(for: account, device: visitor.device)
        else { throw Self.wrongCode }
        await limitForAccount.forget(email)
        return token
    }

    func changePassword(_ request: ChangePasswordRequest, session: Session, address: ClientAddress) async throws {
        try Self.checkNewPassword(request.newPassword)
        _ = try await owner(of: session, password: request.password, address: address)
        try store.changePassword(try await hasher.hash(request.newPassword), keeping: session)
    }

    func account(of session: Session) throws -> Account {
        guard let account = try store.account(id: session.accountID) else {
            throw HTTPError(.unauthorized, message: MESSAGES.SIGNED_OUT)
        }
        return account
    }

    func owner(of session: Session, password: String, address: ClientAddress) async throws -> Account {
        let account = try account(of: session)
        return try await verified(
            account, email: account.email, password: password, address: address, refusal: MESSAGES.WRONG_PASSWORD)
    }

    private func verified(
        _ account: Account?, email: Email, password: String, address: ClientAddress, refusal: String
    ) async throws -> Account {
        try await limitFromAddress.start(address)
        try await limitForAccount.start(email)
        let isRight = try await hasher.matches(password, account?.password)
        guard isRight, let account else { throw HTTPError(.forbidden, message: refusal) }
        await limitFromAddress.takeBack(address)
        await limitForAccount.forget(email)
        return account
    }

    private static var wrongCode: HTTPError { HTTPError(.forbidden, message: MESSAGES.WRONG_CODE) }

    private static func checkNewPassword(_ password: String) throws {
        guard password.utf8.count <= PasswordHasher.MAX_PASSWORD_IN_BYTES else {
            throw HTTPError(.unprocessableContent, message: MESSAGES.LONG_PASSWORD)
        }
        guard password.count >= MIN_PASSWORD_LENGTH else {
            throw HTTPError(.unprocessableContent, message: MESSAGES.SHORT_PASSWORD)
        }
        guard !COMMON_PASSWORDS.contains(password.lowercased()) else {
            throw HTTPError(.unprocessableContent, message: MESSAGES.COMMON_PASSWORD)
        }
    }
}
