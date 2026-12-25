import CoreGraphics

struct PageLayout {
    private let lines: [PlacedLine]
    private let lineHeight: CGFloat
    private let lineSpacing: CGFloat
    private let lineSpacingByIsJapanese: [Bool: CGFloat]

    init(_ lines: [TextLine], imageWidth: Int) {
        let isVertical = lines.isMostlyVertical
        self.lines = lines.map { line in
            var inPageDirection = line
            inPageDirection.isVertical = isVertical
            return PlacedLine(line: line, box: inPageDirection.horizontalFrames(imageWidth: imageWidth).union)
        }
        lineHeight = self.lines.map(\.box.height).median ?? 0
        lineSpacing = Self.typicalSpacing(of: self.lines)
        lineSpacingByIsJapanese = Dictionary(grouping: self.lines, by: \.isJapanese).mapValues(Self.typicalSpacing)
    }

    private static func typicalSpacing(of lines: [PlacedLine]) -> CGFloat {
        lines.compactMap { line in lines.filter(line.isAbove).map { $0.box.midY - line.box.midY }.min() }.median ?? 0
    }

    var glyphs: [Glyph] {
        var glyphs: [Glyph] = []
        var lineNumber = 0
        for paragraph in paragraphs {
            if !glyphs.isEmpty { glyphs.append(Glyph(character: "\n")) }
            for (index, line) in paragraph.enumerated() {
                if index > 0 {
                    Self.joinLineEnd(&glyphs, with: line, isJapanese: line.isJapanese || paragraph[index - 1].isJapanese)
                }
                glyphs += zip(line.characters, line.frames).map { Glyph(character: $0, frame: $1, lineNumber: lineNumber) }
                lineNumber += 1
            }
        }
        return glyphs
    }

    private static func joinLineEnd(_ glyphs: inout [Glyph], with line: TextLine, isJapanese: Bool) {
        guard let last = glyphs.last?.character, let first = line.characters.first else { return }
        let isWordBroken = HYPHENS.contains(last) && glyphs.dropLast().last?.character.isLetter == true
        let isSpaced = isJapanese ? !last.isFullWidth && !first.isFullWidth : !last.isFullWidth || !first.isFullWidth
        if isWordBroken, first.isLowercase || HYPHENS.contains(first) {
            glyphs.removeLast()
        } else if isSpaced {
            glyphs.append(Glyph(character: " "))
        }
    }

    private var paragraphs: [[TextLine]] {
        var paragraphs: [[PlacedLine]] = []
        for block in blocks(ordered(lines)) {
            for (index, line) in block.enumerated() {
                let isContinuation =
                    index == 0
                    ? paragraphs.last.map { Self.continues($0, into: line) } == true
                    : !Self.startsParagraph(line, after: block[index - 1], in: block)
                if isContinuation { paragraphs[paragraphs.count - 1].append(line) } else { paragraphs.append([line]) }
            }
        }
        return paragraphs.map { $0.map(\.line) }
    }

    private func ordered(_ lines: [PlacedLine]) -> [PlacedLine] {
        let minGap = LIMITS.MAX_SPACING_IN_TYPICAL_SPACINGS * lineSpacing - lineHeight
        let parts =
            Self.splitAtWidestGap(lines, widerThan: 0, from: \.minX, to: \.maxX)
            ?? Self.splitAtWidestGap(lines, widerThan: minGap, from: \.minY, to: \.maxY)
        return parts.map { ordered($0) + ordered($1) } ?? Self.orderedByNeighbours(lines)
    }

    private static func splitAtWidestGap(
        _ lines: [PlacedLine], widerThan minGap: CGFloat, from: KeyPath<CGRect, CGFloat>, to: KeyPath<CGRect, CGFloat>
    ) -> ([PlacedLine], [PlacedLine])? {
        let sorted = lines.sorted { $0.box[keyPath: from] < $1.box[keyPath: from] }
        var end = -CGFloat.infinity
        var widest = (gap: minGap, index: 0)
        for (index, line) in sorted.enumerated() {
            let gap = line.box[keyPath: from] - end
            if index > 0, gap > widest.gap { widest = (gap, index) }
            end = max(end, line.box[keyPath: to])
        }
        return widest.index == 0 ? nil : (Array(sorted[..<widest.index]), Array(sorted[widest.index...]))
    }

    private static func orderedByNeighbours(_ lines: [PlacedLine]) -> [PlacedLine] {
        var result: [PlacedLine] = []
        var isPlaced = [Bool](repeating: false, count: lines.count)
        func place(_ index: Int) {
            guard !isPlaced[index] else { return }
            isPlaced[index] = true
            for other in lines.indices where !isPlaced[other] && isBefore(lines[other], lines[index], among: lines) {
                place(other)
            }
            result.append(lines[index])
        }
        let fromTop = lines.indices.sorted {
            (lines[$0].box.midY, lines[$0].box.midX) < (lines[$1].box.midY, lines[$1].box.midX)
        }
        fromTop.forEach(place)
        return result
    }

    private static func isBefore(_ a: PlacedLine, _ b: PlacedLine, among lines: [PlacedLine]) -> Bool {
        if a.isAbove(b) { return true }
        guard !b.isAbove(a), a.box.midX < b.box.midX else { return false }
        let between = min(a.box.midY, b.box.midY)...max(a.box.midY, b.box.midY)
        return !lines.contains {
            between.contains($0.box.midY) && ($0.isAbove(a) || a.isAbove($0)) && ($0.isAbove(b) || b.isAbove($0))
        }
    }

    private func blocks(_ lines: [PlacedLine]) -> [[PlacedLine]] {
        lines.reduce(into: []) { blocks, line in
            if let last = blocks.last?.last, isNextLine(line, after: last) {
                blocks[blocks.count - 1].append(line)
            } else {
                blocks.append([line])
            }
        }
    }

    private func isNextLine(_ line: PlacedLine, after last: PlacedLine) -> Bool {
        let spacing = max(lineSpacingByIsJapanese[last.isJapanese]!, lineSpacingByIsJapanese[line.isJapanese]!)
        return last.isAbove(line) && last.isSameSize(as: line)
            && line.box.midY - last.box.midY < LIMITS.MAX_SPACING_IN_TYPICAL_SPACINGS * spacing
    }

    private static func isList(_ block: [PlacedLine]) -> Bool {
        guard !block[0].line.isVertical else { return false }
        let start = block.map(\.box.minX).min()!
        let end = block.map(\.box.maxX).max()!
        let height = block.map(\.box.height).median!
        let isShort =
            block.count >= LIMITS.MIN_LINES_IN_LIST_WITHOUT_PUNCTUATION
            || end - start < LIMITS.MAX_WORD_COLUMN_WIDTH_IN_LINE_HEIGHTS * height
        if isShort, !block.contains(where: \.isPunctuated) { return true }
        let fullLines = block.count { end - $0.box.maxX < height }
        let typicalWidth = block.dropLast().map { $0.box.maxX - start }.median!
        return fullLines <= LIMITS.MAX_FULL_LINES_IN_LIST
            && typicalWidth < LIMITS.MAX_LIST_LINE_WIDTH_IN_BLOCK_WIDTHS * (end - start)
    }

    private static func startsParagraph(_ line: PlacedLine, after last: PlacedLine, in block: [PlacedLine]) -> Bool {
        if isList(block) || line.startsListItem(in: block) { return true }
        let indent = line.box.minX - last.box.minX
        if last.endsSentence, indent > LIMITS.MIN_PARAGRAPH_INDENT_IN_LINE_HEIGHTS * line.box.height { return true }
        if !last.endsSentence, line.startsWithLowercase { return false }
        return block.map(\.box.maxX).max()! - last.box.maxX > line.spaceForFirstWord
    }

    private static func continues(_ paragraph: [PlacedLine], into line: PlacedLine) -> Bool {
        guard paragraph.count > 1, let last = paragraph.last, !last.endsSentence, last.isSameSize(as: line),
            !line.startsListItem(in: paragraph), line.isJapanese || line.startsWithLowercase
        else { return false }
        return paragraph.map(\.box.maxX).max()! - last.box.maxX < line.spaceForFirstWord
    }
}
