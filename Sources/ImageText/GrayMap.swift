import CoreGraphics

struct GrayMap {
    private(set) var width: Int
    private(set) var height: Int
    var pixels: [UInt8]

    init(_ image: CGImage, scale: CGFloat = 1) { self.init(image, scale: scale, on: SHADES.WHITE) }

    private init(_ image: CGImage, scale: CGFloat, on backdrop: UInt8) {
        width = max(1, Int(CGFloat(image.width) * scale))
        height = max(1, Int(CGFloat(image.height) * scale))
        pixels = [UInt8](repeating: backdrop, count: width * height)
        let area = bounds
        pixels.withUnsafeMutableBytes {
            let context = Self.context(width: width, height: height, data: $0.baseAddress!)
            context.interpolationQuality = .high
            context.draw(image, in: area)
        }
    }

    static func context(width: Int, height: Int, data: UnsafeMutableRawPointer? = nil) -> CGContext {
        CGContext(
            data: data, width: width, height: height, bitsPerComponent: SHADES.BITS_PER_PIXEL, bytesPerRow: width,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    }

    static func opaque(_ image: CGImage) -> CGImage {
        let side = LIMITS.TRANSPARENCY_SAMPLE_SIDE_IN_PIXELS
        let scale = CGFloat(side) / CGFloat(max(image.width, image.height, side))
        let onBlack = GrayMap(image, scale: scale, on: SHADES.BLACK).pixels
        let onWhite = GrayMap(image, scale: scale, on: SHADES.WHITE).pixels
        guard onBlack != onWhite else { return image }
        let ink = onBlack.reduce(0) { $0 + Int($1) }
        let full = onBlack.count * Int(SHADES.WHITE)
        let opacity = full - (onWhite.reduce(0) { $0 + Int($1) } - ink)
        let isLightInkOnTransparency = opacity * 2 < full && ink * 2 > opacity
        return GrayMap(image, scale: 1, on: isLightInkOnTransparency ? SHADES.BLACK : SHADES.WHITE).image
    }

    static func scaled(_ image: CGImage, by scale: CGFloat) -> CGImage {
        scale == 1 ? image : GrayMap(image, scale: scale).image
    }

    var bounds: CGRect { CGRect(x: 0, y: 0, width: width, height: height) }

    var image: CGImage {
        var copy = pixels
        return copy.withUnsafeMutableBytes {
            Self.context(width: width, height: height, data: $0.baseAddress!).makeImage()!
        }
    }

    func cropped(to area: CGRect) -> GrayMap {
        var copy = self
        copy.width = Int(area.width)
        copy.height = Int(area.height)
        copy.pixels = (0..<copy.height).flatMap { row in
            pixels[((Int(area.minY) + row) * width + Int(area.minX))...].prefix(copy.width)
        }
        return copy
    }

    func shadeCounts(inColumns columns: Range<Int>) -> [Int] {
        var counts = [Int](repeating: 0, count: SHADES.COUNT)
        for row in 0..<height {
            for column in columns { counts[Int(pixels[row * width + column])] += 1 }
        }
        return counts
    }

    func medianShade(inColumns columns: Range<Int>) -> Int {
        var seen = 0
        return shadeCounts(inColumns: columns).firstIndex { count in
            seen += count
            return seen * 2 >= columns.count * height
        }!
    }

    private var commonShade: UInt8 {
        let counts = shadeCounts(inColumns: 0..<width)
        return UInt8(counts.indices.max { counts[$0] < counts[$1] }!)
    }

    func blank() -> GrayMap {
        var copy = self
        copy.pixels = [UInt8](repeating: commonShade, count: pixels.count)
        return copy
    }

    func erasing(_ areas: [CGRect]) -> GrayMap {
        var copy = self
        let shade = CGFloat(commonShade) / CGFloat(SHADES.WHITE)
        copy.pixels.withUnsafeMutableBytes {
            let context = Self.context(width: width, height: height, data: $0.baseAddress!)
            context.setFillColor(gray: shade, alpha: 1)
            context.fill(
                areas.map { CGRect(x: $0.minX, y: CGFloat(height) - $0.maxY, width: $0.width, height: $0.height).integral })
        }
        return copy
    }

    func rotatedLeft() -> GrayMap { rotated { column, row in (width - 1 - column) * height + row } }

    func rotatedRight() -> GrayMap { rotated { column, row in column * height + (height - 1 - row) } }

    private func rotated(_ target: (_ column: Int, _ row: Int) -> Int) -> GrayMap {
        var result = self
        result.width = height
        result.height = width
        for row in 0..<height {
            for column in 0..<width { result.pixels[target(column, row)] = pixels[row * width + column] }
        }
        return result
    }
}
