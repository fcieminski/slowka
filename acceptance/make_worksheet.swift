import AppKit
import CoreImage
import UniformTypeIdentifiers

enum PAGE {
    static let SIZE = CGSize(width: 1240, height: 1754)
    static let HEADING_BOX = CGRect(x: 0, y: 0, width: 300, height: 150)
    static let NAME_LINE = CGRect(x: 300, y: 147, width: 880, height: 3)
    static let LEFT = 118.0
    static let NUMBER_LEFT = 76.0
    static let SECOND_COLUMN = 650.0
    static let LINE_HEIGHT = 57.0
}

enum TABLE {
    static let AREA = CGRect(x: 118, y: 560, width: 500, height: 244)
    static let COLUMN_WIDTHS = [128.0, 118.0, 134.0, 120.0]
    static let ROW_HEIGHT = 61.0
    static let TEXT_LEFT = 14.0
    static let TEXT_TOP = 19.0
    static let ROWS = [
        ["｛店｜みせ｝", "｛開｜あ｝く", "｛閉｜し｝まる", "｛休｜やす｝み"],
        ["パン屋", "7時", "18時", "月曜日"],
        ["花屋", "10時", "19時", "水曜日"],
        ["本屋", "9時半", "21時", "なし"],
    ]
}

enum EXERCISES {
    static let PRICES_TOP = 200.0
    static let PRICES = [
        ["｛例｜れい｝：300｛円｜えん｝（さんびゃくえん）"],
        ["1）800｛円｜えん｝（ はっぴゃくえん ）", "4）1200｛円｜えん｝（　　　　　　　　）"],
        ["2）650｛円｜えん｝（　　　　　　　　）", "5）3000｛円｜えん｝（　　　　　　　　）"],
        ["3）990｛円｜えん｝（　　　　　　　　）", "6）8600｛円｜えん｝（　　　　　　　　）"],
    ]
    static let SHOPS_TOP = 566.0
    static let SHOPS = [
        "｛例｜れい｝：｛花屋｜はなや｝は（10）｛時｜じ｝に｛開｜あ｝きます。",
        "1）パン｛屋｜や｝は（　　）｛曜日｜ようび｝に｛休｜やす｝みます。",
        "2）｛本屋｜ほんや｝は（　　）｛時｜じ｝に｛閉｜し｝まります。",
        "3）｛花屋｜はなや｝は（　　）｛時｜じ｝まで｛開｜あ｝いています。",
    ]
    static let SENTENCES_TOP = 890.0
    static let SENTENCES = [
        "｛例｜れい｝：｛毎朝｜まいあさ｝、｛公園｜こうえん｝（まで）｛歩｜ある｝きます。",
        "1）｛兄｜あに｝は｛台所｜だいどころ｝（ で ）｛野菜｜やさい｝（　　）｛切｜き｝っています。",
        "2）｛先月｜せんげつ｝、｛友達｜ともだち｝（ と ）｛高｜たか｝い｛山｜やま｝（　　）｛登｜のぼ｝りました。",
        "3）｛妹｜いもうと｝の｛誕生日｜たんじょうび｝（ に ）｛青｜あお｝い｛帽子｜ぼうし｝（　　）｛買｜か｝いました。",
        "4）｛雨｜あめ｝ですから、｛傘｜かさ｝（　　）｛持｜も｝って｛行｜い｝きましょう。",
        "5）この｛橋｜はし｝（ を ）｛渡｜わた｝ると、｛右｜みぎ｝（　　）｛郵便局｜ゆうびんきょく｝があります。",
        "6）｛祖母｜そぼ｝（　　）｛手紙｜てがみ｝（ を ）｛書｜か｝いて、｛切手｜きって｝を｛貼｜は｝りました。",
        "7）｛部屋｜へや｝の｛電気｜でんき｝（ を ）｛消｜け｝して、｛静｜しず｝かに｛窓｜まど｝を｛閉｜し｝めました。",
        "8）｛夏休｜なつやす｝み（ は ）｛海｜うみ｝の｛近｜ちか｝く（　　）｛旅館｜りょかん｝に｛泊｜と｝まります。",
    ]
}

enum FONTS {
    static let TEXT = NSFont(name: "HiraMinProN-W3", size: 29)!
    static let HEADING = NSFont(name: "HiraginoSans-W7", size: 48)!
    static let NAME = NSFont(name: "HiraginoSans-W6", size: 27)!
    static let NUMBER = NSFont(name: "Helvetica-BoldOblique", size: 29)!
}

enum SCAN {
    static let ROTATION_DEGREES = -0.7
    static let PAPER_SCALE = 0.992
    static let LID_GRAY = 0.22
    static let PAPER_GRAY = 0.95
    static let LIGHT_LOCATIONS: [CGFloat] = [0, 0.14, 0.6, 1]
    static let LIGHT_GRAYS = [0.62, 0.95, 1, 0.86]
    static let BLUR_RADIUS = 0.5
    static let NOISE = -11...11
    static let SPECK_COUNT = 180
    static let SPECK_SIZES: ClosedRange<CGFloat> = 1...4
    static let SPECK_GRAYS: ClosedRange<CGFloat> = 0.1...0.7
    static let JPEG_QUALITY = 0.55
    static let SEED: UInt64 = 20_261_225
}

let GRAY = CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!
let WHOLE_PAGE = CGRect(origin: .zero, size: PAGE.SIZE)

struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state ^ (state >> 32)
    }
}

var random = SeededGenerator(state: SCAN.SEED)

func pageContext() -> CGContext {
    CGContext(
        data: nil, width: Int(PAGE.SIZE.width), height: Int(PAGE.SIZE.height), bitsPerComponent: 8, bytesPerRow: 0,
        space: GRAY, bitmapInfo: CGImageAlphaInfo.none.rawValue)!
}

func fromTop(_ area: CGRect) -> CGRect {
    CGRect(x: area.minX, y: PAGE.SIZE.height - area.maxY, width: area.width, height: area.height)
}

func withFurigana(_ text: String, font: NSFont, ink: NSColor) -> NSAttributedString {
    let style: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: ink]
    let result = NSMutableAttributedString()
    var rest = text[...]
    while let match = rest.firstMatch(of: #/｛([^｜]*)｜([^｝]*)｝/#) {
        result.append(NSAttributedString(string: String(rest[..<match.range.lowerBound]), attributes: style))
        let reading = CTRubyAnnotationCreateWithAttributes(
            .auto, .auto, .before, String(match.output.2) as CFString, [:] as CFDictionary)
        let kanji = NSMutableAttributedString(string: String(match.output.1), attributes: style)
        let whole = NSRange(location: 0, length: kanji.length)
        kanji.addAttribute(NSAttributedString.Key(kCTRubyAnnotationAttributeName as String), value: reading, range: whole)
        result.append(kanji)
        rest = rest[match.range.upperBound...]
    }
    result.append(NSAttributedString(string: String(rest), attributes: style))
    return result
}

func write(_ text: String, x: CGFloat, y: CGFloat, font: NSFont = FONTS.TEXT, ink: NSColor = .black, in context: CGContext) {
    context.textPosition = CGPoint(x: x, y: PAGE.SIZE.height - y - font.pointSize)
    CTLineDraw(CTLineCreateWithAttributedString(withFurigana(text, font: font, ink: ink)), context)
}

func drawHeading(in context: CGContext) {
    context.fill(fromTop(PAGE.HEADING_BOX))
    context.fill(fromTop(PAGE.NAME_LINE))
    write("第9課", x: PAGE.NUMBER_LEFT, y: 78, font: FONTS.HEADING, ink: .white, in: context)
    write("名前", x: 700, y: 108, font: FONTS.NAME, in: context)
}

func drawPrices(in context: CGContext) {
    write("1.", x: PAGE.NUMBER_LEFT, y: EXERCISES.PRICES_TOP, font: FONTS.NUMBER, in: context)
    for (row, columns) in EXERCISES.PRICES.enumerated() {
        for (text, x) in zip(columns, [PAGE.LEFT, PAGE.SECOND_COLUMN]) {
            write(text, x: x, y: EXERCISES.PRICES_TOP + CGFloat(row) * PAGE.LINE_HEIGHT, in: context)
        }
    }
}

func drawTable(in context: CGContext) {
    write("2.", x: PAGE.NUMBER_LEFT, y: TABLE.AREA.minY, font: FONTS.NUMBER, in: context)
    for (row, cells) in TABLE.ROWS.enumerated() {
        var x = TABLE.AREA.minX
        for (text, width) in zip(cells, TABLE.COLUMN_WIDTHS) {
            let y = TABLE.AREA.minY + CGFloat(row) * TABLE.ROW_HEIGHT
            context.stroke(fromTop(CGRect(x: x, y: y, width: width, height: TABLE.ROW_HEIGHT)))
            write(text, x: x + TABLE.TEXT_LEFT, y: y + TABLE.TEXT_TOP, in: context)
            x += width
        }
    }
}

func drawLines(_ lines: [String], x: CGFloat, top: CGFloat, in context: CGContext) {
    for (row, text) in lines.enumerated() {
        write(text, x: x, y: top + CGFloat(row) * PAGE.LINE_HEIGHT, in: context)
    }
}

func printedPage() -> CGImage {
    let context = pageContext()
    context.setFillColor(gray: 1, alpha: 1)
    context.fill(WHOLE_PAGE)
    context.setFillColor(gray: 0, alpha: 1)
    drawHeading(in: context)
    drawPrices(in: context)
    drawTable(in: context)
    drawLines(EXERCISES.SHOPS, x: PAGE.SECOND_COLUMN, top: EXERCISES.SHOPS_TOP, in: context)
    write("3.", x: PAGE.NUMBER_LEFT, y: EXERCISES.SENTENCES_TOP, font: FONTS.NUMBER, in: context)
    drawLines(EXERCISES.SENTENCES, x: PAGE.LEFT, top: EXERCISES.SENTENCES_TOP, in: context)
    write("23", x: PAGE.SIZE.width / 2, y: 1660, font: FONTS.NAME, in: context)
    return context.makeImage()!
}

func laidOnScanner(_ page: CGImage) -> CGImage {
    let context = pageContext()
    context.setFillColor(gray: SCAN.LID_GRAY, alpha: 1)
    context.fill(WHOLE_PAGE)
    context.translateBy(x: WHOLE_PAGE.midX, y: WHOLE_PAGE.midY)
    context.rotate(by: SCAN.ROTATION_DEGREES * .pi / 180)
    context.scaleBy(x: SCAN.PAPER_SCALE, y: SCAN.PAPER_SCALE)
    let sheet = WHOLE_PAGE.offsetBy(dx: -WHOLE_PAGE.midX, dy: -WHOLE_PAGE.midY)
    context.draw(page, in: sheet)
    context.setBlendMode(.multiply)
    context.setFillColor(gray: SCAN.PAPER_GRAY, alpha: 1)
    context.fill(sheet)
    return context.makeImage()!
}

func unevenlyLit(_ page: CGImage) -> CGImage {
    let context = pageContext()
    context.draw(page, in: WHOLE_PAGE)
    context.setBlendMode(.multiply)
    let grays = SCAN.LIGHT_GRAYS.map { CGColor(gray: $0, alpha: 1) } as CFArray
    let light = CGGradient(colorsSpace: GRAY, colors: grays, locations: SCAN.LIGHT_LOCATIONS)!
    context.drawLinearGradient(light, start: .zero, end: CGPoint(x: PAGE.SIZE.width, y: 0), options: [])
    return context.makeImage()!
}

func blurred(_ page: CGImage) -> CGImage {
    let image = CIImage(cgImage: page).clampedToExtent().applyingGaussianBlur(sigma: SCAN.BLUR_RADIUS)
    return CIContext().createCGImage(image, from: WHOLE_PAGE, format: .L8, colorSpace: GRAY)!
}

func dusty(_ page: CGImage) -> CGImage {
    let context = pageContext()
    context.draw(page, in: WHOLE_PAGE)
    for _ in 0..<SCAN.SPECK_COUNT {
        let width = CGFloat.random(in: SCAN.SPECK_SIZES, using: &random)
        let height = CGFloat.random(in: SCAN.SPECK_SIZES, using: &random)
        let x = CGFloat.random(in: 0..<PAGE.SIZE.width, using: &random)
        let y = CGFloat.random(in: 0..<PAGE.SIZE.height, using: &random)
        context.setFillColor(gray: CGFloat.random(in: SCAN.SPECK_GRAYS, using: &random), alpha: 1)
        context.fillEllipse(in: CGRect(x: x, y: y, width: width, height: height))
    }
    return context.makeImage()!
}

func noisy(_ page: CGImage) -> CGImage {
    let context = pageContext()
    context.draw(page, in: WHOLE_PAGE)
    let pixels = UnsafeMutableRawBufferPointer(start: context.data, count: context.bytesPerRow * context.height)
    for index in pixels.indices {
        pixels[index] = UInt8(clamping: Int(pixels[index]) + Int.random(in: SCAN.NOISE, using: &random))
    }
    return context.makeImage()!
}

func save(_ image: CGImage, to path: String) {
    let file = CGImageDestinationCreateWithURL(URL(filePath: path) as CFURL, UTType.jpeg.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(file, image, [kCGImageDestinationLossyCompressionQuality: SCAN.JPEG_QUALITY] as CFDictionary)
    CGImageDestinationFinalize(file)
}

let paper = dusty(laidOnScanner(printedPage()))
let scan = noisy(blurred(unevenlyLit(paper)))
save(scan, to: CommandLine.arguments[1])
