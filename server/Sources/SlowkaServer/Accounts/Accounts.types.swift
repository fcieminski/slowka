import Foundation
import Hummingbird

struct EntryCode: Sendable {
    let text: String
    let isNewAccount: Bool
    let expiresAt: Date
}

struct UnavailableAccountsError: LocalizedError {
    let folder: URL
    let details: String

    var errorDescription: String? {
        """
        Nie udało się otworzyć pliku z kontami (\(details)). Sprawdź, czy na dysku jest wolne miejsce i czy serwer może \
        zapisywać w folderze \(folder.path).
        """
    }
}

struct PasswordHash: Equatable, Sendable {
    let salt: Data
    let hash: Data
}

struct Account: Equatable, Sendable {
    let id: String
    let email: Email
    let password: PasswordHash
}

struct Session: Equatable, Sendable {
    let id: String
    let accountID: String
}

struct Device: Encodable, Equatable, Sendable {
    let id: String
    let name: String
    let lastUsedAt: Date
    let isCurrent: Bool
}

struct AccountCard: ResponseEncodable {
    let email: String
    let devices: [Device]
    let languages: [String]
    let dictionaries: [String]
}

struct Visitor: Sendable {
    let address: ClientAddress
    let device: String
}

struct CodeRequest: Decodable {
    let email: String
}

struct SignInRequest: Decodable {
    let email: String
    let password: String
}

struct SetPasswordRequest: Decodable {
    let email: String
    let code: String
    let password: String
}

struct ChangePasswordRequest: Decodable {
    let password: String
    let newPassword: String
}

struct DeleteAccountRequest: Decodable {
    let password: String
}
