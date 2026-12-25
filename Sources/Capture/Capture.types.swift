import Foundation
import WordModel

public struct Selection: Sendable {
    public var text: String
    public var context: String
    public var offset: Int
    public var joinsLines: Bool
    public var origin: String

    public init(text: String, context: String = "", offset: Int = 0, joinsLines: Bool = true, origin: String = "") {
        self.text = text
        self.context = context
        self.offset = offset
        self.joinsLines = joinsLines
        self.origin = origin
    }
}

public enum CaptureResult: Sendable {
    case word(Word)
    case sentence(SentenceChoice)
}

public struct SentenceChoice: Sendable {
    public struct Piece: Identifiable, Hashable, Sendable {
        public let id: Int
        public let text: String
        public let isWord: Bool
        public let range: Range<String.Index>
    }

    public let text: String
    public let origin: String
    public let pieces: [Piece]
}

public enum CaptureError: LocalizedError {
    case empty
    case tooLong

    public var errorDescription: String? {
        switch self {
        case .empty: "W zaznaczeniu nie ma żadnego słowa."
        case .tooLong: "Zaznaczono za dużo tekstu. Zaznacz jedno słowo albo jedno zdanie."
        }
    }
}

extension JapaneseEntries {
    struct Form {
        let text: String
        var inflectedEntries: Set<Int64> = []
    }
}
