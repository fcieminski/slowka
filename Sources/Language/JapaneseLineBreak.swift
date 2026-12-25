struct JapaneseLineBreak {
    private let text: String
    private let lineEnd: String.Index
    private let nextLineStart: String.Index
    private let words: [Range<String.Index>]

    init(after line: some StringProtocol, gap: String = "", before next: some StringProtocol) {
        text = "\(line)\(gap)\(next)"
        lineEnd = text.index(text.startIndex, offsetBy: line.count)
        nextLineStart = text.index(lineEnd, offsetBy: gap.count)
        words = WordFinder { _ in false }.words(in: text)
    }

    var isInsideWord: Bool {
        words.contains {
            ($0.lowerBound < lineEnd && lineEnd < $0.upperBound)
                || ($0.lowerBound == nextLineStart && Self.NEVER_FIRST_IN_LINE.contains(String(text[$0])))
        }
    }

    var isInsideSentence: Bool {
        if isInsideWord { return true }
        let line = text[..<lineEnd]
        let wordsInLine = words.filter { $0.upperBound <= lineEnd }.map { String(text[$0]) }
        guard let last = wordsInLine.last, line.hasSuffix(last) else { return false }

        let isQuestion = last == PARTICLES.POSSESSIVE && wordsInLine.dropLast().last?.last?.isHiragana == true
        if Self.LINKING_PARTICLES.contains(last), !isQuestion { return true }

        let hasTopic = wordsInLine.dropFirst().contains(PARTICLES.TOPIC)
        let hasComma = line.contains(MARKS.JAPANESE_COMMA)
        if Self.ENDINGS_OF_TITLES.contains(last) || isQuestion { return hasTopic || hasComma }
        return hasTopic && (hasComma || !last.last!.isHiragana)
    }
}
