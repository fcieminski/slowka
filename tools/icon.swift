import AppKit

enum ICON {
    static let SIZES = [16, 32, 128, 256, 512]
    static let SCALES = [1, 2]
    static let DESIGN_SIZE = 1024.0
    static let CENTER = 512.0
    static let TILE_MARGIN = 100.0
    static let TILE_SIZE = 824.0
    static let TILE_RADIUS = 186.0
    static let BOTTOM_COLOR = NSColor(red: 0.13, green: 0.19, blue: 0.47, alpha: 1)
    static let TOP_COLOR = NSColor(red: 0.27, green: 0.37, blue: 0.80, alpha: 1)
    static let READING_COLOR = NSColor(red: 1, green: 0.80, blue: 0.36, alpha: 1)
    static let MIN_PIXELS_WITH_READING = 64
    static let KANJI_FONT = "HiraMinProN-W6"
    static let KANJI_SIZE = 540.0
    static let KANJI_CENTER_WITH_READING = 450.0
    static let READING_FONT = "HiraginoSans-W6"
    static let READING_SIZE = 150.0
    static let READING_CENTER = 800.0
}

func drawGlyph(_ text: String, font: String, size: CGFloat, color: NSColor, center: CGPoint, in context: CGContext) {
    let style: [NSAttributedString.Key: Any] = [.font: NSFont(name: font, size: size)!, .foregroundColor: color]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: style))
    context.textPosition = .zero
    let shape = CTLineGetImageBounds(line, context)
    context.textPosition = CGPoint(x: center.x - shape.midX, y: center.y - shape.midY)
    CTLineDraw(line, context)
}

func drawTile(unit: CGFloat) {
    let origin = ICON.TILE_MARGIN * unit
    let size = ICON.TILE_SIZE * unit
    let radius = ICON.TILE_RADIUS * unit
    let area = CGRect(x: origin, y: origin, width: size, height: size)
    let tile = NSBezierPath(roundedRect: area, xRadius: radius, yRadius: radius)
    NSGradient(starting: ICON.BOTTOM_COLOR, ending: ICON.TOP_COLOR)!.draw(in: tile, angle: 90)
}

func drawIcon(pixels: Int, in context: CGContext) {
    let unit = CGFloat(pixels) / ICON.DESIGN_SIZE
    let hasReading = pixels >= ICON.MIN_PIXELS_WITH_READING
    let kanjiCenter = CGPoint(x: ICON.CENTER * unit, y: (hasReading ? ICON.KANJI_CENTER_WITH_READING : ICON.CENTER) * unit)
    drawTile(unit: unit)
    drawGlyph("語", font: ICON.KANJI_FONT, size: ICON.KANJI_SIZE * unit, color: .white, center: kanjiCenter, in: context)
    guard hasReading else { return }
    let readingCenter = CGPoint(x: ICON.CENTER * unit, y: ICON.READING_CENTER * unit)
    drawGlyph(
        "ご",
        font: ICON.READING_FONT,
        size: ICON.READING_SIZE * unit,
        color: ICON.READING_COLOR,
        center: readingCenter,
        in: context)
}

func icon(pixels: Int) -> Data {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = context
    drawIcon(pixels: pixels, in: context.cgContext)
    return bitmap.representation(using: .png, properties: [:])!
}

let folder = URL(filePath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for size in ICON.SIZES {
    for scale in ICON.SCALES {
        let suffix = scale == 1 ? "" : "@\(scale)x"
        try icon(pixels: size * scale).write(to: folder.appending(path: "icon_\(size)x\(size)\(suffix).png"))
    }
}
