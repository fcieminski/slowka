import AppKit
import Testing

@testable import ImageText

struct FuriganaTests {
    private static let STORY =
        "｛昨日｜きのう｝、｛弟｜おとうと｝と｛一緒｜いっしょ｝に｛動物園｜どうぶつえん｝へ｛行｜い｝った。｛象｜ぞう｝の｛前｜まえ｝で｛写真｜しゃしん｝を｛撮｜と｝った。"
    private static let STORY_WITHOUT_FURIGANA = Sheet.withoutFurigana(STORY)

    private func story(_ text: String = STORY, isVertical: Bool = false, furiganaInk: NSColor? = nil) -> CGImage {
        let size = isVertical ? CGSize(width: 340, height: 480) : CGSize(width: 480, height: 340)
        let area = CGRect(origin: .zero, size: size).insetBy(dx: 40, dy: 30)
        return Sheet(size: size, blocks: [.init(text: text, area: area, isVertical: isVertical, furiganaInk: furiganaInk)]).draw()
    }

    @Test(arguments: [false, true]) func furiganaDoesNotSpoilText(isVertical: Bool) async throws {
        let page = try await READER.read(story(isVertical: isVertical))
        #expect(page.text == Self.STORY_WITHOUT_FURIGANA)
        #expect(page.frames.count == page.text.count)
    }

    @Test(arguments: [false, true]) func furiganaIsAssignedToItsWord(isVertical: Bool) async throws {
        let page = try await READER.read(story(isVertical: isVertical))
        for (word, reading) in [("動物園", "どうぶつえん"), ("弟", "おとうと"), ("った", nil)] {
            #expect(page.furigana(for: try #require(page.text.range(of: word))) == reading)
        }
    }

    @Test(arguments: [0.3, 0.12]) func shadowOnPageDoesNotSpoilText(darkest: CGFloat) async throws {
        #expect(try await READER.read(story().shaded(to: darkest)).text == Self.STORY_WITHOUT_FURIGANA)
    }

    @Test func faintFuriganaDoesNotSpoilText() async throws {
        let page = try await READER.read(story(furiganaInk: NSColor(white: 0.6, alpha: 1)))
        #expect(page.text == Self.STORY_WITHOUT_FURIGANA)
        #expect(page.furigana(for: try #require(page.text.range(of: "動物園"))) == "どうぶつえん")
    }

    @Test func furiganaOfLineReadTwiceIsMovedOnce() async throws {
        let image = story()
        let lines = try await TextRecognizer(languages: ["ja"]).lines(in: image)
        func furigana(of lines: [TextLine]) -> [UInt8] {
            var text = GrayMap(image)
            var furigana = text.blank()
            #expect(FuriganaRemover.moveFurigana(from: &text, to: &furigana, lines: lines))
            return furigana.pixels
        }
        #expect(furigana(of: lines + lines) == furigana(of: lines))
    }

    @Test func charactersInReversedOrderAreNotTakenForFurigana() {
        var text = GrayMap(Sheet(size: CGSize(width: 120, height: 100)).draw())
        var furigana = text.blank()
        for x in 20..<90 { text.pixels[66 * text.width + x] = 0 }
        let frames = [CGRect(x: 60, y: 40, width: 30, height: 30), CGRect(x: 20, y: 40, width: 60, height: 30)]
        let line = TextLine(characters: ["り", "・"], frames: frames, isVertical: false)
        #expect(!FuriganaRemover.moveFurigana(from: &text, to: &furigana, lines: [line]))
    }

    @Test(arguments: [false, true]) func textWithoutFuriganaStaysWhole(isVertical: Bool) async throws {
        let page = try await READER.read(story(Self.STORY_WITHOUT_FURIGANA, isVertical: isVertical))
        #expect(page.text == Self.STORY_WITHOUT_FURIGANA)
        #expect(page.furigana(for: page.text.startIndex..<page.text.endIndex) == nil)
    }
}
