struct LineBreaks {
    private let lines: [Line]

    private init(_ lines: ArraySlice<Substring>) {
        self.lines = lines.reversed().reduce(into: []) { $0.append(Line($1, next: $0.last)) }.reversed()
    }

    static func paragraph(in all: [Substring], around selected: ClosedRange<Int>) -> ClosedRange<Int> {
        let start = max(0, selected.lowerBound - LIMITS.NEARBY_LINES)
        let end = min(all.count, selected.upperBound + LIMITS.NEARBY_LINES + 1)
        let breaks = LineBreaks(all[start..<end])
        var first = selected.lowerBound - start
        var last = selected.upperBound - start
        while first > 0, breaks.isWrapped(first - 1) { first -= 1 }
        while last + 1 < breaks.lines.count, breaks.isWrapped(last) { last += 1 }
        return (start + first)...(start + last)
    }

    private func isWrapped(_ index: Int) -> Bool {
        isLinkedToNext(index) && (lines[index].isUnfinished || lines[index].isWide || reachesSentenceEnd(after: index))
    }

    private func reachesSentenceEnd(after index: Int) -> Bool {
        lines[index + 1].hasSentenceEnd
            || (index + 2 < lines.count && isLinkedToNext(index + 1) && reachesSentenceEnd(after: index + 1))
    }

    private func isLinkedToNext(_ index: Int) -> Bool {
        let line = lines[index]
        guard canContinue(after: index) else { return false }
        if line.isUnfinished || line.isWide || line.endsInsideSentence { return true }

        let column = fullLines(around: index)
        guard !isChat(column, at: line) else { return false }
        if isRunningText(downTo: index) { return true }
        guard line.leadsToNextLine else { return false }
        return column.contains { $0.isRunningText || $0.hasBullet }
            || (column.contains(where: \.hasComma) && column.contains(where: \.endsWithPreposition))
    }

    private func isChat(_ column: ArraySlice<Line>, at line: Line) -> Bool {
        line.isUnspacedJapanese ? column.count <= LIMITS.MAX_FULL_LINES_IN_CHAT : column.allSatisfy(\.startsWithCapital)
    }

    private func canContinue(after index: Int) -> Bool {
        let line = lines[index]
        guard !line.text.isEmpty, let first = lines[index + 1].text.first, canStartContinuation(first) else { return false }
        if startsItem(index + 1) || isTableRow(index) { return false }
        if line.isUnfinished { return true }
        if line.isWide { return (isFull(index) || line.leadsToNextLine || line.isRunningText) && !isListOfTasks(index) }
        return isFull(index) && !line.isTerminated
    }

    private func canStartContinuation(_ character: Character) -> Bool {
        character.isLetter || character.isNumber || character.isCurrencySymbol
            || MARKS.CLOSING_BY_OPENING.keys.contains(character)
    }

    private func isRunningText(downTo index: Int) -> Bool {
        lines[index].isRunningText || (index > 0 && canContinue(after: index - 1) && isRunningText(downTo: index - 1))
    }

    private func fullLines(around index: Int) -> ArraySlice<Line> {
        var first = index
        var last = index + 1
        while first > 0, isFull(first - 1) { first -= 1 }
        while last + 1 < lines.count, isFull(last) { last += 1 }
        return lines[first...last]
    }

    private func startsItem(_ index: Int) -> Bool {
        guard let number = lines[index].labelNumber else { return lines[index].startsLikeItem }
        return lines.contains { $0.labelNumber == number - 1 || $0.labelNumber == number + 1 }
    }

    private func isTableRow(_ index: Int) -> Bool {
        if lines[index].hasColumnGap || lines[index + 1].hasColumnGap { return true }
        let borders = lines[index].cellBorderCount
        guard borders > 0 else { return false }
        let rowsAbove = lines[..<index].reversed().prefix { $0.cellBorderCount == borders }.count
        let rowsFromHere = lines[index...].prefix { $0.cellBorderCount == borders }.count
        return rowsAbove + rowsFromHere >= LIMITS.MIN_TABLE_ROWS
            || (rowsFromHere > 1 && !block(around: index).contains(where: \.hasSentenceEnd))
    }

    private func isListOfTasks(_ index: Int) -> Bool {
        let block = block(around: index)
        return block.count >= LIMITS.MIN_TABLE_ROWS && block.allSatisfy(\.isTask)
    }

    private func isFull(_ index: Int) -> Bool {
        let line = lines[index]
        let next = lines[index + 1].text
        guard !line.text.isEmpty, !next.isEmpty else { return false }
        let block = block(around: index)
        return LetterSpacing.allCases.contains { spacing in
            let width = line.widths[spacing]!
            let columnWidth = block.map { $0.widths[spacing]! }.max()!
            if line.isUnspacedJapanese { return width + LIMITS.JAPANESE_SLACK_IN_LETTER_WIDTHS >= columnWidth }
            let nextWordWidth = spacing.width(of: " " + next.prefix { !$0.isWhitespace })
            return width + nextWordWidth > LIMITS.MIN_FILLED_PART_OF_FULL_LINE * columnWidth
        }
    }

    private func block(around index: Int) -> ArraySlice<Line> {
        var first = index
        var last = index + 1
        while first > max(0, index - LIMITS.BLOCK_LINES_ON_EACH_SIDE), !lines[first - 1].text.isEmpty { first -= 1 }
        while last < min(lines.count - 1, index + 1 + LIMITS.BLOCK_LINES_ON_EACH_SIDE), !lines[last + 1].text.isEmpty {
            last += 1
        }
        return lines[first...last]
    }
}
