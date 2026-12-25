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
            let others = segments.indices.filter { $0 != index }.map { segments[$0] }
            let gaps = zip(segments[index], segments[index].dropFirst()).filter { before, after in
                isColumnGap(from: before.upperBound, to: after.lowerBound, tolerance: boxes[index].height / 2, others: others)
            }
            let edges = [-.infinity] + gaps.map { ($0.upperBound + $1.lowerBound) / 2 } + [.infinity]
            return zip(edges, edges.dropFirst()).compactMap {
                part(of: lines[index], horizontalFrames: frames[index], from: $0, to: $1, ink: segments[index])
            }
        }
    }

    private static func isColumnGap(
        from start: CGFloat, to end: CGFloat, tolerance: CGFloat, others: [[ClosedRange<CGFloat>]]
    ) -> Bool {
        let aligned = others.count { $0.contains { abs($0.lowerBound - end) < tolerance } }
        let crossing = others.count { $0.contains { $0.lowerBound < start - tolerance && $0.upperBound > end + tolerance } }
        return aligned >= LIMITS.MIN_ALIGNED_LINES && aligned > LIMITS.MIN_ALIGNED_LINES_PER_CROSSING_LINE * crossing
    }

    private static func part(
        of line: TextLine, horizontalFrames: [CGRect], from: CGFloat, to: CGFloat, ink: [ClosedRange<CGFloat>]
    ) -> TextLine? {
        let indices = horizontalFrames.indices.filter { horizontalFrames[$0].midX >= from && horizontalFrames[$0].midX < to }
        let ink = ink.filter { $0.lowerBound >= from && $0.upperBound <= to }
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
        return part
    }
}
