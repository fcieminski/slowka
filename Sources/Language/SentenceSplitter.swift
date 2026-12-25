struct SentenceSplitter {
    let text: String
    let scope: Range<String.Index>
    let brackets: [String.Index: String.Index]

    func sentences() -> [Range<String.Index>] {
        var sentences: [Range<String.Index>] = []
        var start = scope.lowerBound
        var index = start
        while index < scope.upperBound {
            let end = endOfUnit(at: index)
            if endsSentence(index..<end, startedAt: start) {
                sentences.append(start..<end)
                start = end
            }
            index = end
        }
        let hasRest = text[start..<scope.upperBound].contains { !$0.isWhitespace }
        return hasRest ? sentences + [start..<scope.upperBound] : sentences
    }

    private func endOfUnit(at index: String.Index) -> String.Index {
        if let end = brackets[index] { return end }
        let next = text.index(after: index)
        guard isTerminator(index) else { return next }
        return text[next..<scope.upperBound].indices.first { !isTerminator($0) && !MARKS.CLOSING.contains(text[$0]) }
            ?? scope.upperBound
    }

    private func endsSentence(_ unit: Range<String.Index>, startedAt start: String.Index) -> Bool {
        if brackets[unit.lowerBound] != nil { return isSentenceInBrackets(unit, startedAt: start) }
        return isTerminator(unit.lowerBound) && isSentenceEnd(unit, startedAt: start)
    }

    private func isSentenceInBrackets(_ unit: Range<String.Index>, startedAt start: String.Index) -> Bool {
        let isFirst = text[start..<unit.lowerBound].allSatisfy(\.isWhitespace)
        guard isFirst || MARKS.OPENING_QUOTES.contains(text[unit.lowerBound]) else { return false }
        let hasEnd = isTerminator(text.index(unit.upperBound, offsetBy: -2)) || isJapaneseSpeech(unit, isFirst: isFirst)
        return hasEnd && !continues(at: unit.upperBound)
    }

    private func isJapaneseSpeech(_ quotation: Range<String.Index>, isFirst: Bool) -> Bool {
        guard MARKS.JAPANESE_OPENING_QUOTES.contains(text[quotation.lowerBound]) else { return false }
        let isLastInLine = quotation.upperBound < scope.upperBound && text[quotation.upperBound].isNewline
        return text[quotation].contains(where: MARKS.FULL_WIDTH_TERMINATORS.contains) || (isFirst && isLastInLine)
    }

    private func isSentenceEnd(_ marks: Range<String.Index>, startedAt start: String.Index) -> Bool {
        guard marks.upperBound < scope.upperBound,
            !text[marks].contains(where: MARKS.FULL_WIDTH_TERMINATORS.contains)
        else { return true }
        let beginning = text[start..<marks.lowerBound]
        if beginning.last?.isUnspaced == true, text[marks.lowerBound] != MARKS.ELLIPSIS { return true }
        guard text[marks.upperBound].isWhitespace, !continues(at: marks.upperBound) else { return false }
        return text[marks] != "." || !isAbbreviated(beginning)
    }

    private func isTerminator(_ index: String.Index) -> Bool { MARKS.TERMINATORS.contains(text[index]) }

    private func continues(at end: String.Index) -> Bool {
        guard let next = text[end..<scope.upperBound].first(where: { !$0.isWhitespace }) else { return false }
        return next.isLowercase || next.isHiragana || MARKS.COMMAS.contains(next) || MARKS.TERMINATORS.contains(next)
    }

    private func isAbbreviated(_ beginning: Substring) -> Bool {
        let words = beginning.suffix(LIMITS.ABBREVIATION_CONTEXT_IN_CHARACTERS)
            .split { !$0.isLetter && !$0.isNumber && $0 != "." }
        guard let word = words.last, word.endIndex == beginning.endIndex else { return false }
        if word.allSatisfy(\.isNumber) {
            return words.count == 1 || Self.WORDS_BEFORE_ORDINAL.contains(words[words.count - 2].lowercased())
        }
        if ABBREVIATIONS.AFTER_YEAR_OR_CENTURY.contains(String(word)) { return words.count <= LIMITS.MAX_WORDS_IN_DATE }
        let lastPart = word.split(separator: ".").last ?? word
        return ABBREVIATIONS.COMMON.contains(String(word)) || (lastPart.count == 1 && lastPart.allSatisfy(\.isUppercase))
    }
}
