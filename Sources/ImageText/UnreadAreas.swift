import CoreGraphics

enum UnreadAreas {
    static func find(in map: GrayMap, lines: [TextLine]) -> [CGRect] {
        guard let lineHeight = lines.map(\.box.height).median else { return [] }
        let margin = LIMITS.MARGIN_IN_LINE_HEIGHTS * lineHeight
        var ink = InkStrip(map, box: map.bounds).ink
        for line in lines { erase(line, sideMargin: lineHeight, from: &ink, page: map.bounds) }
        return inkBands(ink, width: map.width, maxGap: margin)
            .filter {
                $0.height > LIMITS.MIN_HEIGHT_IN_LINE_HEIGHTS * lineHeight
                    && $0.height < LIMITS.MAX_HEIGHT_IN_LINE_HEIGHTS * lineHeight
                    && $0.width > LIMITS.MIN_WIDTH_IN_LINE_HEIGHTS * lineHeight
            }
            .map { $0.insetBy(dx: -margin, dy: -margin).intersection(map.bounds).integral }
    }

    private static func erase(_ line: TextLine, sideMargin: CGFloat, from ink: inout [Bool], page: CGRect) {
        let box = line.box
        let height = box.height * (1 + LIMITS.ERASED_ABOVE_LINE_IN_LINE_HEIGHTS + LIMITS.ERASED_BELOW_LINE_IN_LINE_HEIGHTS)
        let area = CGRect(
            x: box.minX - sideMargin, y: box.minY - LIMITS.ERASED_ABOVE_LINE_IN_LINE_HEIGHTS * box.height,
            width: box.width + 2 * sideMargin, height: height
        ).intersection(page).integral
        guard !area.isEmpty else { return }
        for row in Int(area.minY)..<Int(area.maxY) {
            for column in Int(area.minX)..<Int(area.maxX) { ink[row * Int(page.width) + column] = false }
        }
    }

    private static func inkBands(_ ink: [Bool], width: Int, maxGap: CGFloat) -> [CGRect] {
        var bands: [CGRect] = []
        for row in 0..<(ink.count / width) {
            let columns = (0..<width).filter { ink[row * width + $0] }
            guard let first = columns.first, let last = columns.last,
                CGFloat(columns.count) < LIMITS.MAX_INK_IN_PAGE_WIDTHS * CGFloat(width)
            else { continue }
            let inkRow = CGRect(x: first, y: row, width: last - first + 1, height: 1)
            if let band = bands.last, inkRow.minY - band.maxY < maxGap {
                bands[bands.count - 1] = band.union(inkRow)
            } else {
                bands.append(inkRow)
            }
        }
        return bands
    }
}
