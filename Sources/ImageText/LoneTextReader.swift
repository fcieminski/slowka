import CoreGraphics

struct LoneTextReader {
    let recognizer: TextRecognizer

    func lines(in map: GrayMap) async throws -> [TextLine] {
        guard let source = Self.inkArea(of: map), source.width <= LIMITS.MAX_WIDTH_IN_TEXT_HEIGHTS * source.height else {
            return []
        }
        let height = LIMITS.COPY_HEIGHT_IN_PIXELS
        let scale = height / source.height
        let copies = (0..<LIMITS.COPIES).map {
            CGRect(x: CGFloat($0) * source.width * scale, y: 0, width: source.width * scale, height: height)
        }
        let found = try await recognizer.lines(in: Self.sheet(of: map.image.cropping(to: source)!, copies: copies))
        let readings = copies.map { copy in found.compactMap { Self.part(of: $0, in: copy, movedTo: source) } }
        let agreed = readings.first { reading in
            !reading.isEmpty && readings.count { $0.map(\.text) == reading.map(\.text) } >= LIMITS.MIN_AGREEING_COPIES
        }
        return agreed ?? []
    }

    private static func inkArea(of map: GrayMap) -> CGRect? {
        guard let ink = InkStrip(map, box: map.bounds).inkBox else { return nil }
        let margin = LIMITS.MARGIN_IN_TEXT_HEIGHTS * ink.height
        return ink.insetBy(dx: -margin, dy: -margin).intersection(map.bounds).integral
    }

    private static func sheet(of image: CGImage, copies: [CGRect]) -> CGImage {
        let size = copies.union
        let context = GrayMap.context(width: Int(size.width.rounded(.up)), height: Int(size.height))
        context.interpolationQuality = .high
        for copy in copies { context.draw(image, in: copy) }
        return context.makeImage()!
    }

    private static func part(of line: TextLine, in copy: CGRect, movedTo source: CGRect) -> TextLine? {
        let indices = line.frames.indices.filter { copy.contains(line.frames[$0].center) }
        guard !indices.isEmpty else { return nil }
        let move = CGAffineTransform(translationX: -copy.minX, y: -copy.minY)
            .concatenating(CGAffineTransform(scaleX: source.width / copy.width, y: source.height / copy.height))
            .concatenating(CGAffineTransform(translationX: source.minX, y: source.minY))
        return line.part(indices).mapFrames { $0.applying(move) }
    }
}
