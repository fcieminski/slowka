import CoreGraphics

struct InkStrip {
    let box: CGRect
    private(set) var ink: [Bool] = []
    private(set) var textBand: ClosedRange<CGFloat> = 0...0

    private let left: Int
    private let top: Int
    private let width: Int
    private let height: Int
    private let heightAbove: CGFloat
    private let mapWidth: Int
    private let columnBrightness: [Int]
    private let evenShades: [UInt8]
    private let inkThreshold: Int
    private let isLightOnDark: Bool
    private let backgroundShade: Int
    private var slope: CGFloat = 0

    init(_ map: GrayMap, box: CGRect, sideMargin: CGFloat = 0, heightAbove: CGFloat = 0) {
        self.box = box
        self.heightAbove = heightAbove
        mapWidth = map.width
        left = max(0, Int(box.minX - sideMargin))
        top = max(0, Int(box.minY - heightAbove))
        width = max(1, min(map.width, Int(box.maxX + sideMargin)) - left)
        height = max(1, min(map.height, Int(box.maxY) + 1) - top)

        var strip = map.cropped(to: CGRect(x: left, y: top, width: width, height: height))
        columnBrightness = Self.columnBrightness(
            of: strip, sampleWidth: LIMITS.BRIGHTNESS_SAMPLE_WIDTH_IN_BOX_HEIGHTS * box.height)
        for index in strip.pixels.indices {
            strip.pixels[index] = UInt8(clamping: Int(strip.pixels[index]) - columnBrightness[index % width])
        }
        evenShades = strip.pixels

        let counts = strip.shadeCounts(inColumns: 0..<width)
        (inkThreshold, isLightOnDark) = Self.inkThreshold(for: counts)
        let backgroundShades = isLightOnDark ? 0...inkThreshold : (inkThreshold + 1)...Int(GrayMap.SHADES.WHITE)
        backgroundShade = backgroundShades.max { counts[$0] < counts[$1] }!
        ink = ink(threshold: inkThreshold)
    }

    private static func columnBrightness(of strip: GrayMap, sampleWidth: CGFloat) -> [Int] {
        let count = max(1, Int(CGFloat(strip.width) / max(sampleWidth, 1)))
        let width = CGFloat(strip.width) / CGFloat(count)
        let typicalShade = strip.medianShade(inColumns: 0..<strip.width)
        let samples = (0..<count).map { index in
            let start = Int(CGFloat(index) * width)
            let end = max(Int(CGFloat(index + 1) * width), start + 1)
            return strip.medianShade(inColumns: start..<end) - typicalShade
        }
        return (0..<strip.width).map { column in
            let position = min(max((CGFloat(column) + 0.5) / width - 0.5, 0), CGFloat(count - 1))
            let index = min(Int(position), max(count - 2, 0))
            let next = samples[min(index + 1, count - 1)]
            return samples[index] + Int((CGFloat(next - samples[index]) * (position - CGFloat(index))).rounded())
        }
    }

    private static func inkThreshold(for shadeCounts: [Int]) -> (threshold: Int, isLightOnDark: Bool) {
        let total = shadeCounts.reduce(0, +)
        let sum = shadeCounts.indices.reduce(0) { $0 + $1 * shadeCounts[$1] }
        var best = (score: 0.0, threshold: 0, darkCount: 0)
        var darkCount = 0
        var darkSum = 0
        for shade in shadeCounts.indices.dropLast() {
            darkCount += shadeCounts[shade]
            darkSum += shade * shadeCounts[shade]
            let lightCount = total - darkCount
            guard darkCount > 0, lightCount > 0 else { continue }
            let difference = Double(darkSum) / Double(darkCount) - Double(sum - darkSum) / Double(lightCount)
            let score = Double(darkCount) * Double(lightCount) * difference * difference
            if score > best.score { best = (score, shade, darkCount) }
        }
        return (best.threshold, best.darkCount * 2 > total)
    }

    private func ink(threshold: Int) -> [Bool] { evenShades.map { (Int($0) > threshold) == isLightOnDark } }

    mutating func addFaintInk() { ink = ink(threshold: (inkThreshold + backgroundShade) / 2) }

    func backgroundShade(at x: CGFloat) -> UInt8 {
        let column = min(max(Int(x) - left, 0), width - 1)
        return UInt8(clamping: backgroundShade + columnBrightness[column])
    }

    func sharpness(slope: CGFloat) -> CGFloat { inkInRows(slope: slope).counts.reduce(0) { $0 + CGFloat($1 * $1) } }

    private func inkInRows(slope: CGFloat) -> (firstRow: Int, counts: [Int]) {
        let shifts = [left, left + width].map { slope * CGFloat($0) }
        let firstRow = top - Int(shifts.max()!.rounded(.up)) - 1
        let lastRow = top + height - Int(shifts.min()!.rounded(.down))
        var counts = [Int](repeating: 0, count: lastRow + 1 - firstRow)
        for row in max(0, Int(box.minY) - top)..<height {
            for column in 0..<width where ink[row * width + column] {
                counts[Int(levelRow(of: row * width + column, slope: slope).rounded()) - firstRow] += 1
            }
        }
        return (firstRow, counts)
    }

    mutating func findTextBand(slope: CGFloat, characterSize: CGFloat) {
        self.slope = slope
        let (firstRow, counts) = inkInRows(slope: slope)
        guard let start = counts.firstIndex(where: { $0 > 0 }), let end = counts.lastIndex(where: { $0 > 0 }) else { return }
        var edge = start
        let bandHeight = max(1, Int(LIMITS.DENSEST_ROWS_HEIGHT_IN_CHARACTER_SIZES * characterSize))
        if end - start >= max(bandHeight, Int(characterSize)) {
            edge = Self.startOfDensestRows(counts, in: start...end, height: bandHeight)
            let maxShift = Int(LIMITS.MAX_BAND_EDGE_SHIFT_IN_CHARACTER_SIZES * characterSize)
            edge = (max(start, edge - maxShift)...min(end, edge + maxShift)).min { counts[$0] < counts[$1] }!
        }
        let bandStart = CGFloat(firstRow + edge)
        textBand = bandStart...(bandStart + characterSize)
    }

    private static func startOfDensestRows(_ counts: [Int], in rows: ClosedRange<Int>, height: Int) -> Int {
        var densest = rows.lowerBound
        var sum = counts[densest..<(densest + height)].reduce(0, +)
        var largestSum = sum
        for row in (rows.lowerBound + 1)...(rows.upperBound - height + 1) {
            sum += counts[row + height - 1] - counts[row - 1]
            if sum >= largestSum { (largestSum, densest) = (sum, row) }
        }
        return densest
    }

    private var inkColumns: [Int] {
        (0..<width).filter { column in (0..<height).contains { ink[$0 * width + column] } }
    }

    var inkBox: CGRect? {
        let columns = inkColumns
        let rows = (0..<height).filter { row in ink[(row * width)..<((row + 1) * width)].contains(true) }
        guard let first = columns.first, let last = columns.last else { return nil }
        return CGRect(x: left + first, y: top + rows.first!, width: last - first + 1, height: rows.last! - rows.first! + 1)
    }

    func segments(maxGap: CGFloat) -> [ClosedRange<CGFloat>] {
        inkColumns.reduce(into: []) { segments, column in
            let x = CGFloat(left + column)
            if let last = segments.last, x - last.upperBound <= maxGap {
                segments[segments.count - 1] = last.lowerBound...(x + 1)
            } else {
                segments.append(x...(x + 1))
            }
        }
    }

    func blobsAboveTextBand() -> [Blob] {
        var unvisited = ink
        return ink.indices.compactMap { start in
            guard unvisited[start], levelRow(of: start, slope: slope) < textBand.lowerBound else { return nil }
            let blob = blob(takeConnectedInk(from: start, in: &unvisited))
            let isWhole =
                blob.box.minX > CGFloat(left) && blob.box.maxX < CGFloat(left + width)
                && blob.box.minY > textBand.lowerBound - heightAbove
            return isWhole ? blob : nil
        }
    }

    private func takeConnectedInk(from start: Int, in unvisited: inout [Bool]) -> [Int] {
        unvisited[start] = false
        var waiting = [start]
        var connected: [Int] = []
        while let index = waiting.popLast() {
            connected.append(index)
            let column = index % width
            let row = index / width
            for nearRow in max(0, row - 1)...min(height - 1, row + 1) {
                for nearColumn in max(0, column - 1)...min(width - 1, column + 1) where unvisited[nearRow * width + nearColumn] {
                    unvisited[nearRow * width + nearColumn] = false
                    waiting.append(nearRow * width + nearColumn)
                }
            }
        }
        return connected
    }

    func partAboveTextBand(_ blob: Blob) -> Blob {
        let indices = blob.pixels.map { ($0 / mapWidth - top) * width + $0 % mapWidth - left }
        return self.blob(indices.filter { levelRow(of: $0, slope: slope) < textBand.lowerBound })
    }

    private func blob(_ indices: [Int]) -> Blob {
        let columns = indices.map { $0 % width + left }
        let rows = indices.map { levelRow(of: $0, slope: slope) }
        let box = CGRect(
            x: CGFloat(columns.min()!), y: rows.min()!, width: CGFloat(columns.max()! - columns.min()! + 1),
            height: rows.max()! - rows.min()! + 1)
        return Blob(box: box, pixels: indices.map { (top + $0 / width) * mapWidth + left + $0 % width })
    }

    private func levelRow(of index: Int, slope: CGFloat) -> CGFloat {
        CGFloat(top + index / width) - slope * CGFloat(left + index % width)
    }
}
