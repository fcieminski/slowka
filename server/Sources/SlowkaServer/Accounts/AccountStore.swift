import Foundation
import WordModel

public final class AccountStore: Sendable {
    private let database: Database

    public init(folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        do {
            database = try Database(path: folder.appending(path: FILES.DATABASE).path)
            try database.execute(ACCOUNT_QUERIES.SCHEMA)
        } catch let error as DatabaseError where !error.isDamage {
            throw UnavailableAccountsError(folder: folder, details: error.message)
        }
    }

    func createCode(for email: Email, now: Date = Date()) throws -> EntryCode {
        let code = try unsavedCode(for: email, now: now)
        try save(code, for: email)
        return code
    }

    func unsavedCode(for email: Email, now: Date = Date()) throws -> EntryCode {
        EntryCode(
            text: Secret.code(), isNewAccount: try account(email: email) == nil,
            expiresAt: now.addingTimeInterval(LIFETIMES.ENTRY_CODE_IN_SECONDS))
    }

    func save(_ code: EntryCode, for email: Email) throws {
        let values: [SQLValue] = [.text(email.text), .text(Secret.codeHash(code.text)), .date(code.expiresAt)]
        try database.run(ACCOUNT_QUERIES.SET_CODE, values)
    }

    func deleteExpired(now: Date = Date()) throws {
        try database.run(ACCOUNT_QUERIES.DELETE_EXPIRED_CODES, [.date(now)])
        try database.run(ACCOUNT_QUERIES.DELETE_UNUSED_SESSIONS, [.date(Self.oldestUse(now))])
        try database.execute(ACCOUNT_QUERIES.EMPTY_JOURNAL)
    }

    func signOutEverywhere(_ email: Email) throws -> Bool {
        guard let account = try account(email: email) else { return false }
        try database.run(ACCOUNT_QUERIES.DELETE_CODE, [.text(email.text)])
        try database.run(ACCOUNT_QUERIES.DELETE_SESSIONS, [.text(account.id)])
        return true
    }

    func account(email: Email) throws -> Account? {
        try database.query(ACCOUNT_QUERIES.ACCOUNT_BY_EMAIL, [.text(email.text)], Account.init).first
    }

    func account(id: String) throws -> Account? {
        try database.query(ACCOUNT_QUERIES.ACCOUNT_BY_ID, [.text(id)], Account.init).first
    }

    func languages(of accountID: String) throws -> [String] {
        let saved = try database.query(ACCOUNT_QUERIES.FIND_LANGUAGES, [.text(accountID)]) { $0.text(0) }.first
        return saved?.components(separatedBy: Self.LANGUAGE_SEPARATOR) ?? Languages.USUAL
    }

    func changeLanguages(of accountID: String, _ change: ([String]) throws -> [String]) throws {
        try database.transaction {
            let changed = try change(languages(of: accountID)).joined(separator: Self.LANGUAGE_SEPARATOR)
            try database.run(ACCOUNT_QUERIES.SET_LANGUAGES, [.text(accountID), .text(changed)])
        }
    }

    func accepts(code: String, for email: Email, now: Date = Date()) throws -> Bool {
        let values: [SQLValue] = [.text(email.text), .text(Secret.codeHash(code)), .date(now)]
        return try !database.query(ACCOUNT_QUERIES.FIND_CODE, values) { $0.text(0) }.isEmpty
    }

    func setPassword(_ password: PasswordHash, for email: Email, code: String, now: Date = Date()) throws -> Account? {
        try database.transaction {
            guard try accepts(code: code, for: email, now: now) else { return nil }
            let values: [SQLValue] = [
                .text(UUID().uuidString), .text(email.text), .bytes(password.salt), .bytes(password.hash), .date(now),
            ]
            let id = try database.query(ACCOUNT_QUERIES.SET_PASSWORD, values) { $0.text(0) }[0]
            try database.run(ACCOUNT_QUERIES.DELETE_CODE, [.text(email.text)])
            try database.run(ACCOUNT_QUERIES.DELETE_SESSIONS, [.text(id)])
            return Account(id: id, email: email, password: password)
        }
    }

    func changePassword(_ password: PasswordHash, keeping session: Session) throws {
        try database.transaction {
            let values: [SQLValue] = [.bytes(password.salt), .bytes(password.hash), .text(session.id)]
            try database.run(ACCOUNT_QUERIES.CHANGE_PASSWORD, values)
            try database.run(ACCOUNT_QUERIES.DELETE_OTHER_SESSIONS, [.text(session.accountID), .text(session.id)])
            try database.run(ACCOUNT_QUERIES.DELETE_CODE_OF_ACCOUNT, [.text(session.accountID)])
        }
    }

    func delete(_ account: Account) throws {
        try database.run(ACCOUNT_QUERIES.DELETE_CODE, [.text(account.email.text)])
        try database.run(ACCOUNT_QUERIES.DELETE_ACCOUNT, [.text(account.id)])
        try database.execute(ACCOUNT_QUERIES.EMPTY_JOURNAL)
    }

    func addSession(for account: Account, device: String, now: Date = Date()) throws -> String? {
        let token = Secret.token()
        let values: [SQLValue] = [
            .text(UUID().uuidString), .text(Secret.hash(token)), .text(device), .date(now), .text(account.id),
            .bytes(account.password.hash),
        ]
        return try database.query(ACCOUNT_QUERIES.ADD_SESSION, values) { _ in token }.first
    }

    func session(token: String, now: Date = Date()) throws -> Session? {
        let values: [SQLValue] = [.text(Secret.hash(token)), .date(Self.oldestUse(now))]
        let found = try database.query(ACCOUNT_QUERIES.FIND_SESSION, values) { Session(id: $0.text(0), accountID: $0.text(1)) }
        guard let session = found.first else { return nil }
        let lastMark = now.addingTimeInterval(-Self.SECONDS_BETWEEN_USE_MARKS)
        try? database.run(ACCOUNT_QUERIES.MARK_USE, [.date(now), .text(session.id), .date(lastMark)])
        return session
    }

    func devices(of session: Session, now: Date = Date()) throws -> [Device] {
        try database.query(ACCOUNT_QUERIES.DEVICES, [.text(session.accountID), .date(Self.oldestUse(now))]) {
            let id = $0.text(0)
            return Device(id: id, name: $0.text(1), lastUsedAt: $0.date(2), isCurrent: id == session.id)
        }
    }

    func signOut(sessionID: String, accountID: String) throws {
        try database.run(ACCOUNT_QUERIES.DELETE_SESSION, [.text(sessionID), .text(accountID)])
    }

    private static func oldestUse(_ now: Date) -> Date { now.addingTimeInterval(-LIFETIMES.UNUSED_SESSION_IN_SECONDS) }
}

extension Account {
    fileprivate init(_ row: Database.Row) {
        id = row.text(0)
        email = Email(saved: row.text(1))
        password = PasswordHash(salt: row.bytes(2), hash: row.bytes(3))
    }
}
