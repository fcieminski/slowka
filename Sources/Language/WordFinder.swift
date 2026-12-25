import WordModel

public struct WordFinder: Sendable {
    private let isKnown: @Sendable (String) -> Bool

    public init(isKnown: @escaping @Sendable (String) -> Bool) {
        self.isKnown = isKnown
    }

    public func words(in text: String) -> [Range<String.Index>] {
        var words: [Range<String.Index>] = []
        var position = text.startIndex
        while let start = text[position...].indices.first(where: { Self.isInsideWord(text, $0) }) {
            let end = Self.runEnd(text, from: start)
            words += split(text, start..<end)
            position = end
        }
        return words
    }

    public func word(in text: String, at index: String.Index) -> Range<String.Index>? {
        guard index < text.endIndex, Self.isInsideWord(text, index) else { return nil }
        let start = text[..<index].indices.reversed().prefix { Self.isInsideWord(text, $0) }.last ?? index
        return split(text, start..<Self.runEnd(text, from: index)).first { $0.contains(index) }
    }

    public static func sentence(in text: String, around word: Range<String.Index>, joinsLines: Bool = true) -> FoundSentence {
        guard let sentence = SentenceFinder(text: text, joinsLines: joinsLines).sentence(around: word) else {
            return FoundSentence("")
        }
        return FoundSentence(in: text, sentence, word: word)
    }

    public func sentencePart(in text: String, around word: Range<String.Index>, joinsLines: Bool, length: Int) -> FoundSentence {
        guard let sentence = SentenceFinder(text: text, joinsLines: joinsLines).sentence(around: word) else {
            return FoundSentence("")
        }
        return SentencePart(finder: self, text: text, sentence: sentence, word: word.clamped(to: sentence)).shortened(to: length)
    }

    public static func isJapaneseParticle(_ word: String) -> Bool { PARTICLES.NOT_OFFERED_FOR_SAVING.contains(word) }

    private static func runEnd(_ text: String, from start: String.Index) -> String.Index {
        text[start...].indices.first { !isInsideWord(text, $0) } ?? text.endIndex
    }

    private static func isInsideWord(_ text: String, _ index: String.Index) -> Bool {
        let character = text[index]
        guard let joiner = WORD_JOINERS.first(where: { $0.characters.contains(character) }) else {
            return character.isLetter || character.isNumber
        }
        guard index > text.startIndex, text.index(after: index) < text.endIndex else { return false }
        return joiner.joins(text[text.index(before: index)]) && joiner.joins(text[text.index(after: index)])
    }

    private func split(_ text: String, _ run: Range<String.Index>) -> [Range<String.Index>] {
        guard Script.isUnspaced(String(text[run])) else { return [run] }
        return JapaneseSplitter(isKnown: isKnown).words(in: text, run)
    }
}
