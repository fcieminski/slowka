public struct FoundSentence: Sendable {
    public let text: String
    public let wordStart: String.Index?

    public init(_ text: String, wordStart: String.Index? = nil) {
        self.text = text
        self.wordStart = wordStart
    }

    public init(_ text: String, endingFromWord ending: String) {
        let hasWord = !ending.isEmpty && text.hasSuffix(ending)
        self.init(text, wordStart: hasWord ? text.index(text.endIndex, offsetBy: -ending.count) : nil)
    }

    init(in text: String, _ range: Range<String.Index>, word: Range<String.Index>) {
        let joiner = LineJoiner(spacingOf: text[range])
        let ending = text[word.clamped(to: range).lowerBound..<range.upperBound]
        self.init(joiner.oneLine(text[range]), endingFromWord: joiner.oneLine(ending))
    }

    public var endingFromWord: String { wordStart.map { String(text[$0...]) } ?? "" }
}

extension JapaneseReading {
    struct Token {
        let range: Range<String.Index>
        let reading: String
    }

    struct Run {
        var text: String
        let isKana: Bool
    }
}
