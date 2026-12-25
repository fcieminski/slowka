import CoreGraphics

struct PlacedLine {
    let line: TextLine
    let box: CGRect

    var isJapanese: Bool { line.isJapanese }
    var endsSentence: Bool { line.characters.last.map(Self.SENTENCE_ENDS.contains) == true }
    var isPunctuated: Bool { line.characters.contains { Self.SENTENCE_ENDS.contains($0) || Self.COMMAS.contains($0) } }
    var startsWithLowercase: Bool { line.characters.first?.isLowercase == true }

    private var characterWidth: CGFloat {
        box.width / (CGFloat(line.characters.count) - LIMITS.BLANK_LINE_ENDS_IN_CHARACTER_WIDTHS)
    }

    func isAbove(_ other: PlacedLine) -> Bool {
        let sharedWidth = min(box.maxX, other.box.maxX) - max(box.minX, other.box.minX)
        let height = min(box.height, other.box.height)
        let isAligned = abs(box.minX - other.box.minX) < LIMITS.MAX_INDENT_IN_LINE_HEIGHTS * height
        let minWidth = isAligned ? 0 : LIMITS.MIN_SHARED_WIDTH_IN_LINE_HEIGHTS * min(height, box.width, other.box.width)
        return sharedWidth > minWidth && box.midY < other.box.midY
    }

    func isSameSize(as other: PlacedLine) -> Bool {
        func isClose(_ a: CGFloat, _ b: CGFloat) -> Bool { max(a, b) < LIMITS.MAX_SIZE_RATIO * min(a, b) }
        return line.isVertical == other.line.isVertical
            && (isClose(box.height, other.box.height) || isClose(characterWidth, other.characterWidth))
    }

    var listNumber: Int? {
        let digits = line.characters.prefix(while: \.isNumber)
        let rest = line.characters.dropFirst(digits.count)
        guard LIMITS.LIST_NUMBER_DIGITS.contains(digits.count), rest.first.map(Self.LIST_NUMBER_ENDS.contains) == true,
            rest.dropFirst().first?.isNumber != true
        else { return nil }
        return digits.compactMap(\.wholeNumberValue).reduce(0) { 10 * $0 + $1 }
    }

    func startsListItem(in block: [PlacedLine]) -> Bool {
        guard let listNumber, line.characters.contains(where: \.isUnspaced) else { return false }
        let isOrdinal = !isJapanese && line.characters.first(where: \.isLetter)?.isLowercase == true
        return !isOrdinal
            || block.contains {
                $0.isAbove(self) && $0.listNumber == listNumber - 1 || isAbove($0) && $0.listNumber == listNumber + 1
            }
    }

    var spaceForFirstWord: CGFloat {
        let characters = line.characters
        let leadingJapanese = characters.prefix(1).count(where: \.isUnspaced)
        let latinLength = characters.dropFirst(leadingJapanese).prefix { !$0.isWhitespace && !$0.isUnspaced }.count
        let length = isJapanese ? characters.prefix(while: \.isKanji).count : leadingJapanese + latinLength
        let slack =
            isJapanese ? LIMITS.JAPANESE_LINE_END_SLACK_IN_LINE_HEIGHTS : LIMITS.LINE_END_SLACK_IN_LINE_HEIGHTS
        return box.width * CGFloat(length) / CGFloat(characters.count) + box.height * slack
    }
}
