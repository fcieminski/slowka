import Foundation

public struct LineJoiner {
    private let gapBetweenJapaneseWords: String
    private let gapAfterJapaneseComma: String

    public init(spacingOf text: Substring) {
        gapBetweenJapaneseWords = String(text.firstMatch(of: PATTERNS.SPACE_BETWEEN_JAPANESE_WORDS)?.1 ?? "")
        gapAfterJapaneseComma = String(text.firstMatch(of: PATTERNS.SPACE_AFTER_JAPANESE_COMMA)?.1 ?? "")
    }

    public func oneLine(_ text: Substring) -> String {
        text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .reduce(into: "") { result, line in
                if endsWithBrokenWord(result, continuedBy: line) {
                    result.removeLast()
                } else {
                    result += gap(between: result, and: line)
                }
                result += line
            }
    }

    private func endsWithBrokenWord(_ text: String, continuedBy line: String) -> Bool {
        text.last.map(MARKS.HYPHENS.contains) == true && text.dropLast().last?.isLetter == true
            && line.first?.isLowercase == true
    }

    private func gap(between text: String, and line: String) -> String {
        guard let end = text.last, let start = line.first else { return "" }
        if MARKS.HYPHENS.contains(end), text.dropLast().last?.isWhitespace == false { return "" }
        if MARKS.JAPANESE_COMMAS.contains(end) { return gapAfterJapaneseComma }
        guard isUnspaced(end) || isUnspaced(start) else { return " " }
        guard !gapBetweenJapaneseWords.isEmpty else { return "" }
        let wordStart = text.lastIndex(where: \.isWhitespace).map(text.index(after:)) ?? text.startIndex
        let isInsideWord = JapaneseLineBreak(after: text[wordStart...], before: line.prefix { !$0.isWhitespace }).isInsideWord
        return isInsideWord ? "" : gapBetweenJapaneseWords
    }

    private func isUnspaced(_ character: Character) -> Bool {
        character.isUnspaced || Self.UNSPACED_MARKS.contains(character)
    }
}
