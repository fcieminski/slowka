import Foundation
import WordStore

public struct SyncRequest: Codable, Sendable {
    public let serverRun: UUID?
    public let after: Int64
    public let changes: [WordChange]

    public init(serverRun: UUID?, after: Int64, changes: [WordChange]) {
        self.serverRun = serverRun
        self.after = after
        self.changes = changes
    }
}

public struct SyncReply: Codable, Sendable {
    public let serverRun: UUID
    public let revision: Int64
    public let changes: [WordChange]

    public init(serverRun: UUID, revision: Int64, changes: [WordChange]) {
        self.serverRun = serverRun
        self.revision = revision
        self.changes = changes
    }
}

public struct SyncConnection: Codable, Equatable, Sendable {
    public let server: URL
    public let email: String
    public let token: String

    public init(server: URL, email: String, token: String) {
        self.server = server
        self.email = email
        self.token = token
    }
}

public enum SyncError: LocalizedError, Equatable {
    case wrongAddress
    case unencrypted
    case unreachable
    case signedOut
    case refused(String)
    case notSlowka

    public var errorDescription: String? {
        switch self {
        case .wrongAddress: TEXTS.WRONG_ADDRESS
        case .unencrypted: TEXTS.UNENCRYPTED
        case .unreachable: TEXTS.UNREACHABLE
        case .signedOut: TEXTS.SIGNED_OUT
        case .refused(let message): message
        case .notSlowka: TEXTS.NOT_SLOWKA
        }
    }
}

struct SignIn: Encodable {
    let email: String
    let password: String
}

struct Refusal: Decodable {
    struct Details: Decodable {
        let message: String
    }
    let error: Details
}
