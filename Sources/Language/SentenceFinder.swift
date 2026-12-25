struct SentenceFinder {
    let text: String
    let joinsLines: Bool

    func sentence(around range: Range<String.Index>) -> Range<String.Index>? {
        let paragraph = paragraph(around: range)
        let brackets = brackets(in: paragraph)
        let quotation = brackets.map { text.index(after: $0.key)..<text.index(before: $0.value) }
            .filter { $0.lowerBound <= range.lowerBound && range.upperBound <= $0.upperBound }
            .filter { SentenceSplitter(text: text, scope: $0, brackets: brackets).sentences().count > 1 }
            .max { $0.lowerBound < $1.lowerBound }
        let found = SentenceSplitter(text: text, scope: quotation ?? paragraph, brackets: brackets).sentences()
            .filter { $0.overlaps(range) }
        guard let first = found.first, let last = found.last else { return nil }
        return first.lowerBound..<last.upperBound
    }

    private func paragraph(around range: Range<String.Index>) -> Range<String.Index> {
        let lines = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        guard let first = lines.lastIndex(where: { $0.startIndex <= range.lowerBound }) else { return range }
        let selected = first...(lines.lastIndex { $0.startIndex < range.upperBound } ?? first)
        let paragraph = joinsLines ? LineBreaks.paragraph(in: lines, around: selected) : selected
        return lines[paragraph.lowerBound].startIndex..<lines[paragraph.upperBound].endIndex
    }

    private func brackets(in scope: Range<String.Index>) -> [String.Index: String.Index] {
        var pairs: [String.Index: String.Index] = [:]
        var open: [String.Index] = []
        for index in text[scope].indices {
            if let start = open.last, closes(index, bracketAt: start) {
                pairs[start] = text.index(after: index)
                open.removeLast()
            } else if MARKS.CLOSING_BY_OPENING.keys.contains(text[index]) {
                open.append(index)
            }
        }
        return pairs
    }

    private func closes(_ index: String.Index, bracketAt start: String.Index) -> Bool {
        MARKS.CLOSING_BY_OPENING[text[start]]!.contains(text[index]) && !isListNumber(before: index)
    }

    private func isListNumber(before mark: String.Index) -> Bool {
        let beginning = text[..<mark].reversed().drop(while: \.isNumber)
        guard beginning.startIndex.base < mark else { return false }
        guard let previous = beginning.first(where: { $0.isNewline || !$0.isWhitespace }) else { return true }
        return previous.isNewline || MARKS.FULL_WIDTH_TERMINATORS.contains(previous)
    }
}
