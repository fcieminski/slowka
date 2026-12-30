import CoreGraphics

enum ColumnSplitter {
    static func split(_ lines: [TextLine], on map: GrayMap) -> [TextLine] {
        let horizontal = lines.filter { !$0.isVertical }
        let vertical = lines.filter(\.isVertical)
        return split(horizontal, on: map, imageWidth: map.width)
            + (vertical.isEmpty ? [] : split(vertical, on: map.rotatedLeft(), imageWidth: map.width))
    }

    private static func split(_ lines: [TextLine], on map: GrayMap, imageWidth: Int) -> [TextLine] {
        let frames = lines.map { $0.horizontalFrames(imageWidth: imageWidth) }
        let boxes = frames.map(\.union)
        let segments = boxes.map {
            InkStrip(map, box: $0).segments(maxGap: LIMITS.MIN_COLUMN_GAP_IN_LINE_HEIGHTS * $0.height)
        }
        return lines.indices.flatMap { index in
            let others = lines.indices.filter { $0 != index }
            let gaps = zip(segments[index], segments[index].dropFirst()).filter { before, after in
                isColumnGap(
                    from: before.upperBound, to: after.lowerBound, tolerance: boxes[index].height / 2,
                    otherSegments: others.map { segments[$0] }, otherBoxes: others.map { boxes[$0] })
            }
            let edges = [-.infinity ... -.infinity] + gaps.map { $0.upperBound...$1.lowerBound } + [.infinity ... .infinity]
            return zip(edges, edges.dropFirst()).compactMap {
                part(of: lines[index], horizontalFrames: frames[index], from: $0, to: $1, ink: segments[index])
            }
        }
    }

    private static func isColumnGap(
        from start: CGFloat, to end: CGFloat, tolerance: CGFloat, otherSegments: [[ClosedRange<CGFloat>]], otherBoxes: [CGRect]
    ) -> Bool {
        let aligned = otherSegments.count { $0.contains { abs($0.lowerBound - end) < tolerance } }
        let crossing = otherSegments.count {
            $0.contains { $0.lowerBound < start - tolerance && $0.upperBound > end + tolerance }
        }
        return aligned > LIMITS.MIN_ALIGNED_LINES_PER_CROSSING_LINE * crossing
            && (aligned >= LIMITS.MIN_ALIGNED_LINES || isAnotherRowSplit(at: end, tolerance: tolerance, boxes: otherBoxes))
    }

    private static func isAnotherRowSplit(at end: CGFloat, tolerance: CGFloat, boxes: [CGRect]) -> Bool {
        boxes.contains { right in
            abs(right.minX - end) < tolerance
                && boxes.contains { left in
                    left.maxX < right.minX && left.minY < right.midY && right.midY < left.maxY
                        && left.width > LIMITS.MIN_COLUMN_WIDTH_IN_LINE_HEIGHTS * left.height
                }
        }
    }

    private static func part(
        of line: TextLine, horizontalFrames: [CGRect], from: ClosedRange<CGFloat>, to: ClosedRange<CGFloat>,
        ink: [ClosedRange<CGFloat>]
    ) -> TextLine? {
        let indices = cutIndex(at: from, in: line, horizontalFrames)..<cutIndex(at: to, in: line, horizontalFrames)
        let ink = ink.filter { $0.lowerBound >= from.upperBound && $0.upperBound <= to.lowerBound }
        guard !indices.isEmpty, let start = ink.first?.lowerBound, let end = ink.last?.upperBound else { return nil }
        var part = line.part(indices)
        for (position, index) in indices.enumerated() {
            let low = min(max(horizontalFrames[index].minX, start), end)
            let high = max(min(horizontalFrames[index].maxX, end), low)
            let frame = line.frames[index]
            part.frames[position] =
                line.isVertical
                ? CGRect(x: frame.minX, y: low, width: frame.width, height: high - low)
                : CGRect(x: low, y: frame.minY, width: high - low, height: frame.height)
        }
        return part.withoutSpaceAtEnds
    }

    private static func cutIndex(at gap: ClosedRange<CGFloat>, in line: TextLine, _ horizontalFrames: [CGRect]) -> Int {
        let middle = (gap.lowerBound + gap.upperBound) / 2
        let shift = LIMITS.MAX_CUT_SHIFT_IN_LINE_HEIGHTS * horizontalFrames.union.height
        let area = (gap.lowerBound - shift)...(gap.upperBound + shift)
        func distance(_ index: Int) -> CGFloat { abs(horizontalFrames[index].midX - middle) }
        let spaces = line.characters.indices.filter {
            line.characters[$0].isWhitespace && area.contains(horizontalFrames[$0].midX)
        }
        return spaces.min { distance($0) < distance($1) }
            ?? horizontalFrames.firstIndex { $0.midX >= middle } ?? horizontalFrames.count
    }
}
