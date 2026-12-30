import Foundation

struct Mail: Encodable, Equatable, Sendable {
    enum CodingKeys: String, CodingKey {
        case from, to, subject, text
        case replyTo = "reply_to"
    }

    let from: String
    let to: String
    let replyTo: String
    let subject: String
    let text: String
}

struct Letter: Sendable {
    let subject: String
    let text: @Sendable (_ code: String, _ website: String) -> String
}

struct UnsentMailError: Error {
    let details: String
}

protocol Mailer: Sendable {
    func send(_ mail: Mail) async throws
}
