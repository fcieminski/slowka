struct SentencePart {
    let finder: WordFinder
    let text: String
    let sentence: Range<String.Index>
    let word: Range<String.Index>

    func shortened(to length: Int) -> FoundSentence {
        let room = length - 2 * Self.ELLIPSIS.count - text[word].count
        guard room >= 0 else { return FoundSentence("") }
        let before = text[sentence.lowerBound..<word.lowerBound]
        let after = text[word.upperBound..<sentence.upperBound]
        let left = min(before.count, max(room / 2, room - after.count))
        let right = min(after.count, room - left)
        let start = left == before.count ? before.startIndex : start(in: before.suffix(left))
        let end = right == after.count ? after.endIndex : end(in: after.prefix(right))

        let part = FoundSentence(in: text, start..<end, word: word)
        let opening = start > sentence.lowerBound ? Self.ELLIPSIS : ""
        let closing = end < sentence.upperBound ? Self.ELLIPSIS : ""
        return FoundSentence(opening + part.text + closing, endingFromWord: part.endingFromWord + closing)
    }

    private func start(in side: Substring) -> String.Index {
        let half = side.prefix(side.count / 2).indices
        if let mark = half.first(where: isBreak) ?? half.first(where: isSpace) { return text.index(after: mark) }
        return words(in: side).dropFirst().first?.lowerBound ?? side.startIndex
    }

    private func end(in side: Substring) -> String.Index {
        let half = side.suffix(side.count / 2).indices
        return half.last(where: isBreak) ?? half.last(where: isSpace) ?? words(in: side).last?.lowerBound ?? side.endIndex
    }

    private func isBreak(_ index: String.Index) -> Bool {
        if BREAKS.ANYWHERE.contains(text[index]) { return true }
        let next = text.index(after: index)
        return BREAKS.BEFORE_SPACE.contains(text[index]) && next < text.endIndex && text[next].isWhitespace
    }

    private func isSpace(_ index: String.Index) -> Bool { text[index].isWhitespace && !text[index].isNewline }

    private func words(in side: Substring) -> [Range<String.Index>] {
        let string = String(side)
        func index(_ place: String.Index) -> String.Index {
            text.index(side.startIndex, offsetBy: string.distance(from: string.startIndex, to: place))
        }
        return finder.words(in: string).map { index($0.lowerBound)..<index($0.upperBound) }
    }
}
