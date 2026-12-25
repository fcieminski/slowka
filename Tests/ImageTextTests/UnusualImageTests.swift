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
