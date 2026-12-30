import AppKit
import Testing

@testable import ImageText

struct UnusualImageTests {
    private func image(_ text: String, side: CGFloat, size: CGFloat, ink: NSColor = .black, paper: NSColor? = .white) -> CGImage {
        let width = side * CGFloat(max(1, text.count))
        let area = CGRect(x: (side - size) / 2, y: 0, width: width, height: side)
        return Sheet(
            size: CGSize(width: width, height: side), ink: ink, paper: paper, blocks: [.init(text: text, area: area, size: size)]
        ).draw()
    }

    @Test(arguments: ["岩", "鐘", "弓", "糸", "庭", "滝", "旗", "泉"]) func singleKanjiIsRead(kanji: String) async throws {
        let page = try await READER.read(image(kanji, side: 60, size: 40))
        #expect(page.text == kanji)
        let frame = try #require(page.frames.first ?? nil)
        #expect(frame.contains(CGPoint(x: 30, y: 30)))
    }

    @Test(arguments: ["時計", "一人", "山川", "口紅", "二十日", "出口"], [false, true])
    func shortWordIsRead(word: String, isVertical: Bool) async throws {
        let length = CGFloat(word.count) * 24 + 24
        let size = isVertical ? CGSize(width: 40, height: length) : CGSize(width: length, height: 40)
        let area = CGRect(origin: .zero, size: size).insetBy(dx: 6, dy: 6)
        let image = Sheet(size: size, blocks: [.init(text: word, area: area, size: 20, isVertical: isVertical)]).draw()
        let page = try await READER.read(image)
        #expect(page.text == word)
        for (index, frame) in page.frames.enumerated() {
            let middle = (CGFloat(index) + 0.5) * 20 + 6
            let point = isVertical ? CGPoint(x: frame!.midX, y: middle) : CGPoint(x: middle, y: frame!.midY)
            #expect(frame!.contains(point), "\(word) \(index)")
        }
    }

    @Test(arguments: [("if", 32), ("it", 40), ("koń", 32), ("mąż", 32), ("library", 40)])
    func loneLatinWordIsRead(word: String, size: CGFloat) async throws {
        #expect(try await READER.read(latinImage(word, size: size)).text == word)
    }

    @Test func loneLetterIsReadWithoutJapanese() async throws {
        #expect(try await ImageReader(languages: ["en", "pl"]).read(latinImage("A", size: 40)).text == "A")
    }

    private func latinImage(_ word: String, size: CGFloat) -> CGImage {
        let width = (word as NSString).size(withAttributes: [.font: NSFont(name: "Helvetica", size: size)!]).width
        let area = CGRect(x: 0.6 * size, y: 0.6 * size, width: width + 0.5 * size, height: 1.5 * size)
        let canvas = CGSize(width: width + 1.2 * size, height: 2.2 * size)
        return Sheet(size: canvas, blocks: [.init(text: word, area: area, size: size, font: "Helvetica")]).draw()
    }

    @Test(arguments: [("一人", 16), ("弓", 20)]) func whiteTextOnBlackIsRead(word: String, size: CGFloat) async throws {
        let image = image(word, side: 1.5 * size, size: size, ink: .white, paper: .black)
        #expect(try await READER.read(image).text == word)
    }

    @Test(arguments: ["終了", "戻る"]) func textOnButtonIsRead(word: String) async throws {
        let button = CGRect(x: 10, y: 10, width: 96, height: 48)
        let text = Sheet.Block(text: word, area: CGRect(x: 24, y: 10, width: 72, height: 36), size: 24)
        let context = Sheet.context(width: 116, height: 68)
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: 116, height: 68))
        context.draw(Sheet(size: button.size, ink: .white, paper: .darkGray, blocks: [text]).draw(), in: button)
        #expect(try await READER.read(context.makeImage()!).text == word)
    }

    @Test(arguments: [
        [
            Sheet.Block(text: "猫", area: CGRect(x: 30, y: 20, width: 80, height: 90), size: 60),
            Sheet.Block(text: "ねこ", area: CGRect(x: 44, y: 84, width: 60, height: 40), size: 16),
        ],
        [
            Sheet.Block(text: "春夏", area: CGRect(x: 30, y: 20, width: 80, height: 40), size: 20),
            Sheet.Block(text: "秋冬", area: CGRect(x: 30, y: 50, width: 80, height: 40), size: 20),
        ],
        [
            Sheet.Block(text: "春", area: CGRect(x: 20, y: 18, width: 60, height: 40), size: 20),
            Sheet.Block(text: "秋", area: CGRect(x: 80, y: 18, width: 60, height: 40), size: 20),
        ],
        [
            Sheet.Block(text: "東京", area: CGRect(x: 10, y: 18, width: 80, height: 50), size: 32),
            Sheet.Block(text: "大阪", area: CGRect(x: 122, y: 18, width: 80, height: 50), size: 32),
        ],
    ])
    func twoShortTextsStaySeparate(blocks: [Sheet.Block]) async throws {
        let size = CGSize(width: blocks.map(\.area).union.maxX + 10, height: blocks.map(\.area).union.maxY + 10)
        let text = try await READER.read(Sheet(size: size, blocks: blocks).draw()).text
        #expect(text.split(whereSeparator: \.isWhitespace).map(String.init) == blocks.map(\.text))
    }

    @Test func tinyImageIsRead() async throws { #expect(try await READER.read(image("犬", side: 30, size: 22)).text == "犬") }

    @Test(arguments: [NSColor.black, .white]) func textOnTransparentBackgroundIsRead(ink: NSColor) async throws {
        #expect(try await READER.read(image("動物園の象", side: 48, size: 40, ink: ink, paper: nil)).text == "動物園の象")
    }

    @Test func smallTextOnTallImageIsRead() async throws {
        let sentences = (1...60).map { "\($0)番目の客は駅前の店で青い傘を買いました。" }
        let blocks = sentences.enumerated().map {
            Sheet.Block(text: $1, area: CGRect(x: 40, y: 30 + $0 * 62, width: 700, height: 40), size: 16)
        }
        let text = try await READER.read(Sheet(size: CGSize(width: 800, height: 3800), blocks: blocks).draw()).text
        #expect(text.components(separatedBy: "番目の客は駅前の店で青い傘を買いました。").count - 1 == sentences.count)
    }

    @Test func emptyImageGivesError() async {
        await #expect(throws: ImageReadError.self) { try await READER.read(image("", side: 200, size: 20)) }
    }

    @Test func preparationPageIsRead() async throws {
        let text = try await READER.read(PreparationPage.drawn()).text
        for word in ["日本語", "polskie", "العربي", "हिन्दी"] { #expect(text.contains(word)) }
    }

    @Test func blackImageGivesError() async {
        await #expect(throws: ImageReadError.self) { try await READER.read(image("", side: 200, size: 20, paper: .black)) }
    }

    @Test(arguments: [("i", 18), ("…", 24), ("—", 48)]) func unreadableMarkGivesError(mark: String, size: CGFloat) async {
        await #expect(throws: ImageReadError.self) { try await READER.read(latinImage(mark, size: size)) }
    }

    @Test func smallKanaStaysSmall() async throws {
        let area = CGRect(x: 10, y: 10, width: 28, height: 100)
        let block = Sheet.Block(text: "りょこう", area: area, size: 20, isVertical: true)
        #expect(try await READER.read(Sheet(size: CGSize(width: 48, height: 110), blocks: [block]).draw()).text == "りょこう")
    }

    @Test func onePixelIsNotText() async {
        var map = GrayMap(Sheet(size: CGSize(width: 300, height: 200)).draw())
        map.pixels[50 * map.width + 50] = 0
        let image = map.image
        await #expect(throws: ImageReadError.self) { try await READER.read(image) }
    }

    @Test(arguments: [1, 2, 3]) func imageWithOnlyThinLineGivesError(lineHeight: Int) async {
        var map = GrayMap(Sheet(size: CGSize(width: 1200, height: 800)).draw())
        for pixel in 0..<(lineHeight * map.width) { map.pixels[400 * map.width + pixel] = 0 }
        let image = map.image
        await #expect(throws: ImageReadError.self) { try await READER.read(image) }
    }

    @Test func framesOfHugeImageAreInItsPixels() async throws {
        let area = CGRect(x: 1000, y: 5000, width: 3000, height: 1000)
        let sheet = Sheet(size: CGSize(width: 5000, height: 7000), blocks: [.init(text: "動物園の象", area: area, size: 200)])
        let page = try await READER.read(sheet.draw())
        let frame = try #require(page.frames.first ?? nil)
        #expect(page.text == "動物園の象")
        #expect(frame.contains(CGPoint(x: 1100, y: 5130)))
    }
}
