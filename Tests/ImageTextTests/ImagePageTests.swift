import CoreGraphics
import Testing

@testable import ImageText

struct ImagePageTests {
    private let page = Self.page([("昨", 0, 0), ("日", 24, 0), ("は", 48, 0), ("動", 0, 50), ("物", 24, 50), ("園", 48, 50)])

    private static func page(
        _ characters: [(Character, x: Int, y: Int)], height: Int = 20, furigana: [Int: ImagePage.Reading] = [:]
    ) -> ImagePage {
        let glyphs = characters.map { character, x, y in
            PageLayout.Glyph(character: character, frame: CGRect(x: x, y: y, width: 20, height: height), lineNumber: y)
        }
        return ImagePage(glyphs, readings: glyphs.indices.map { furigana[$0] ?? .init() }, scale: 1)
    }

    @Test func clickHitsCharacterUnderPoint() async throws {
        let text = "夕方には空が黄色に染まり、煙突から細い煙が昇った。母は庭で洗濯物を取り込んでいる。"
        let area = CGRect(x: 30, y: 22, width: 315, height: 120)
        let sheet = Sheet(size: CGSize(width: 375, height: 143), blocks: [.init(text: text, area: area, size: 15)])
        let page = try await READER.read(sheet.draw())
        for (number, character) in text.prefix(12).enumerated() {
            #expect(page.character(at: 30 + (Double(number) + 0.5) * 15, 30) == character)
        }
    }

    @Test func clickHitsNearestCharacter() {
        #expect(page.character(at: 30, 10) == "日")
        #expect(page.character(at: 21, 10) == "昨")
        #expect(page.character(at: 23, 10) == "日")
        #expect(page.character(at: 30, 45) == "物")
    }

    @Test func clickOnEmptyPlaceHitsNothing() {
        #expect(page.character(at: 30, 35) == nil)
        #expect(page.character(at: 200, 10) == nil)
    }

    @Test func clickOnFuriganaHitsKanjiBelow() {
        let page = Self.page(
            [("昨", 0, 0), ("日", 24, 0), ("弟", 0, 34), ("と", 24, 34)], height: 30,
            furigana: [2: .init(text: "おとうと", frame: CGRect(x: 0, y: 26, width: 20, height: 8))])
        #expect(page.character(at: 10, 29) == "弟")
        #expect(page.character(at: 10, 15) == "昨")
        #expect(page.character(at: 34, 29) == "日")
    }

    @Test func clickOnUnreadFuriganaHitsKanjiBelow() throws {
        let page = Self.page(
            [("弟", 0, 20), ("と", 24, 20), ("犬", 0, 60), ("と", 24, 60)],
            furigana: [0: .init(text: "おとうと", frame: CGRect(x: 0, y: 6, width: 20, height: 12))])
        #expect([38, 45, 50, 58].map { page.character(at: 10, $0) } == ["弟", "弟", "犬", "犬"])
        #expect(page.furigana(for: try #require(page.text.range(of: "犬"))) == nil)
    }

    @Test func selectionHasOneFrameForEachLine() {
        let range = page.text.index(after: page.text.startIndex)..<page.text.index(page.text.startIndex, offsetBy: 5)
        #expect(
            page.frames(for: range) == [CGRect(x: 24, y: 0, width: 44, height: 20), CGRect(x: 0, y: 50, width: 44, height: 20)])
    }
}
