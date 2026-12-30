import Foundation

public struct Email: Hashable, Sendable {
    public let text: String

    public init?(_ typed: String) {
        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.utf8.count <= Self.MAX_LENGTH_IN_BYTES else { return nil }
        let text = trimmed.lowercased()
        guard text.wholeMatch(of: /[^@]+@[^@]+\.[^@]+/) != nil,
            text.wholeMatch(of: /[^\s\p{Cc}<>,;"]+/) != nil
        else {
            return nil
        }
        self.text = text
    }

    init(saved: String) { text = saved }
}
