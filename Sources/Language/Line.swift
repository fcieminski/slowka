import Foundation

final class Line {
    let text: String
    private let next: Line?
    private let original: Substring

    init(_ line: Substring, next: Line?) {
        original = line
        text = line.trimmingCharacters(in: .whitespaces)
        self.next = next
    }

    lazy var widths: [LetterSpacing: Double] = {
        let withoutTrailingSpaces = original.reversed().drop(while: \.isWhitespace)
        return Dictionary(uniqueKeysWithValues: LetterSpacing.allCases.map { ($0, $0.width(of: withoutTrailingSpaces)) })
    }()
    lazy var isWide = original.count + original.count(where: \.isUnspaced) >= Self.MIN_WIDE_LINE_WIDTH

    lazy var isUnfinished = text.last.map(Self.UNFINISHED_ENDINGS.contains) ?? false
    lazy var isTerminated =
        !endsWithAbbreviation && !text.hasSuffix(Self.TIME_ENDING)
        && text.last { !MARKS.CLOSING.contains($0) }.map(MARKS.TERMINATORS.contains) ?? false
    private lazy var endsWithAbbreviation =
        text.last == "." && ABBREVIATIONS.COMMON.contains { text.hasSuffix(" \($0).") }
    private lazy var hasSentenceEndInside =
        text.dropLast().contains(where: MARKS.FULL_WIDTH_TERMINATORS.contains)
        || text.matches(of: PATTERNS.SENTENCE_END_INSIDE).contains { !ABBREVIATIONS.COMMON.contains(String($0.1)) }
    lazy var hasSentenceEnd = isTerminated || hasSentenceEndInside

    lazy var labelNumber = text.prefixMatch(of: PATTERNS.LABEL).map { match in
        Int(match.1) ?? Self.LETTER_LABEL_OFFSET + Int(match.1.unicodeScalars.first!.value)
    }
    lazy var startsLikeItem = text.prefixMatch(of: PATTERNS.ITEM_START) != nil
    lazy var hasBullet = text.prefixMatch(of: PATTERNS.BULLET) != nil
    lazy var hasColumnGap =
        text.matches(of: PATTERNS.COLUMN_GAP).last.map { text[..<$0.range.lowerBound].count(where: \.isLetter) > 1 } ?? false
    lazy var cellBorderCount = hasSentenceEnd ? 0 : text.matches(of: PATTERNS.CELL_BORDER).count
    lazy var isTask = startsWithCapital && !hasSentenceEnd && !isUnfinished
    lazy var startsWithCapital = text.first?.isUppercase == true

    private lazy var lastWord = String(text.split { !$0.isLetter }.last ?? "")
    private lazy var endsWithLinkingWord =
        !WORDS.NOT_LINKING_CAPITALS.contains(lastWord) && WORDS.LINKING.contains(lastWord.lowercased())
    lazy var endsWithPreposition = WORDS.PREPOSITIONS.contains(lastWord.lowercased())
    lazy var hasComma = text.contains(", ") || text.last == ","

    private lazy var japaneseSidesOfBreak = [text.last(where: \.isLetter), next?.text.first(where: \.isLetter)].count {
        $0?.isUnspaced == true
    }
    private lazy var isJapanese = japaneseSidesOfBreak == 2
    private lazy var hasSpacesBetweenJapaneseWords = [text, next?.text ?? ""].contains {
        $0.contains(LineJoiner.PATTERNS.SPACE_BETWEEN_JAPANESE_WORDS)
    }
    lazy var isUnspacedJapanese = isJapanese && !hasSpacesBetweenJapaneseWords

    lazy var endsInsideSentence =
        isJapanese
        ? JapaneseLineBreak(after: text, gap: hasSpacesBetweenJapaneseWords ? " " : "", before: next?.text ?? "").isInsideSentence
        : japaneseSidesOfBreak == 0 && (endsWithAbbreviation || endsWithLinkingWord)
    lazy var leadsToNextLine =
        endsInsideSentence || (japaneseSidesOfBreak == 0 && (endsWithPreposition || next?.text.first?.isLowercase == true))
    lazy var isRunningText = hasSentenceEndInside || endsInsideSentence
}
