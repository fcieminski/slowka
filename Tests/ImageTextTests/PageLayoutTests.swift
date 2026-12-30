import CoreGraphics
import Testing

@testable import ImageText

struct PageLayoutTests {
    private static let SMALL_CHARACTER = CGSize(width: 9.5, height: 9.5)
    private static let NARROW_CHARACTER = CGSize(width: 9.5, height: 20)

    @Test func columnsAreReadOneAfterAnother() async throws {
        let left = "The baker opened his shop before dawn and lit the old oven."
        let right = "His daughter carried the warm bread to the market square."
        let sheet = Sheet(
            size: CGSize(width: 760, height: 320),
            blocks: [
                .init(text: left, area: CGRect(x: 30, y: 30, width: 320, height: 280), size: 22, font: "Helvetica"),
                .init(text: right, area: CGRect(x: 390, y: 30, width: 320, height: 280), size: 22, font: "Helvetica"),
            ])
        #expect(try await READER.read(sheet.draw()).text == left + "\n" + right)
    }

    private func split(_ lines: [TextLine], drawn texts: [(text: String, x: CGFloat, y: CGFloat)]) -> [String] {
        let blocks = texts.map {
            Sheet.Block(text: $0.text, area: CGRect(x: $0.x, y: $0.y, width: 400, height: 40), size: 20, font: "Helvetica")
        }
        let map = GrayMap(Sheet(size: CGSize(width: 600, height: 160), blocks: blocks).draw())
        return ColumnSplitter.split(lines, on: map).map(\.text)
    }

    @Test func numberStaysWithItsTextWhenAnotherRowIsReadInPieces() {
        let lines = [
            TextLine("1.   Piekarz otworzył", x: 20, y: 20), TextLine("2.", x: 20, y: 60),
            TextLine("Kowal zamknął", x: 120, y: 60),
        ]
        let drawn: [(String, CGFloat, CGFloat)] = [
            ("1.", 20, 20), ("Piekarz otworzył", 120, 20), ("2.", 20, 60), ("Kowal zamknął", 120, 60),
        ]
        #expect(split(lines, drawn: drawn) == lines.map(\.text))
    }

    @Test func wordIsNotCutWhenItsFramesStartTooEarly() {
        let left = "left column here "
        var glued = TextLine(left + "right column", x: 20, y: 20, characterSize: CGSize(width: 9.5, height: 20))
        for index in left.count..<glued.characters.count {
            glued.frames[index] = CGRect(x: 184 + CGFloat(index - left.count) * 10, y: 20, width: 10, height: 20)
        }
        let others = [60, 100].map { TextLine("next row", x: 220, y: $0, characterSize: CGSize(width: 10, height: 20)) }
        let drawn: [(String, CGFloat, CGFloat)] = [
            ("left column here", 20, 20), ("right column", 220, 20), ("next row", 220, 60), ("next row", 220, 100),
        ]
        #expect(split([glued] + others, drawn: drawn).prefix(2) == ["left column here", "right column"])
    }

    @Test func firstCharacterThatCoversGapStaysInItsColumn() {
        let texts: [(String, CGFloat, CGFloat)] = [
            ("山の道を歩く", 20, 20), ("秋がすきです", 180, 20), ("花がさいた", 20, 60), ("川の水は青い", 180, 60),
            ("鳥がないた", 20, 100), ("空がきれいだ", 180, 100),
        ]
        var lines = texts.map { TextLine($0.0, x: $0.1, y: $0.2) }
        var glued = lines[0]
        glued.characters += lines[1].characters
        glued.frames += [lines[1].frames[0].union(lines[0].frames.last!.offsetBy(dx: 20, dy: 0))] + lines[1].frames.dropFirst()
        lines.replaceSubrange(0...1, with: [glued])
        #expect(split(lines, drawn: texts).prefix(2) == ["山の道を歩く", "秋がすきです"])
    }

    @Test func narrowColumnsOfTableAreSeparate() async throws {
        let rows = [["水", "みず", "a drink"], ["火", "ひ", "a fire"], ["木", "き", "a tree"], ["金", "きん", "a coin"]]
        let blocks = rows.enumerated().flatMap { number, row in
            zip(row, [28, 84, 168]).map { text, x in
                Sheet.Block(text: text, area: CGRect(x: x, y: 15 + number * 48, width: 180, height: 44), size: 28)
            }
        }
        let text = try await READER.read(Sheet(size: CGSize(width: 350, height: 220), blocks: blocks).draw()).text
        #expect(text == (0..<3).map { column in rows.map { $0[column] }.joined(separator: "\n") }.joined(separator: "\n"))
    }

    @Test func verticalTiersAreReadFromTopToBottom() async throws {
        let top = "春になると川の水が増えて、魚がたくさん戻ってくる。"
        let bottom = "冬は雪が深いので、村の人は家で白い紙を作っている。"
        let sheet = Sheet(
            size: CGSize(width: 260, height: 620),
            blocks: [
                .init(text: top, area: CGRect(x: 30, y: 30, width: 200, height: 260), isVertical: true),
                .init(text: bottom, area: CGRect(x: 30, y: 340, width: 200, height: 260), isVertical: true),
            ])
        #expect(try await READER.read(sheet.draw()).text.filter { $0 != "\n" } == top + bottom)
    }

    @Test func linesOfOneParagraphAreJoined() async throws {
        let text =
            "Za oknem rozciągał się piękny kra-\njobraz, ale nikt z podróżnych nie\npatrzył w tę stronę.\nPociąg jechał dalej."
        let area = CGRect(x: 30, y: 30, width: 690, height: 400)
        let sheet = Sheet(
            size: CGSize(width: 740, height: 440), blocks: [.init(text: text, area: area, size: 36, font: "Helvetica")])
        let page = try await READER.read(sheet.draw())
        #expect(
            page.text
                == "Za oknem rozciągał się piękny krajobraz, ale nikt z podróżnych nie patrzył w tę stronę.\nPociąg jechał dalej."
        )
        #expect(page.frames.count == page.text.count)
    }

    @Test func spacingOfAnotherLanguageDoesNotSplitParagraph() {
        let japanese = ["雪が溶けるころ、村の人は屋根の修理を始", "める。古い瓦を一枚ずつ外していくのだ。"]
        let polish = [
            "listonosz z małego miasta przez wiele lat", "nosił tę samą torbę, aż pękła jesienią na",
            "śliskim chodniku i wszystkie jego kartki", "rozsypały się po ulicy tuż przed świętami",
        ]
        let lines =
            TextLine.stacked(japanese, spacing: 60)
            + TextLine.stacked(polish, top: 160, spacing: 28, characterSize: Self.SMALL_CHARACTER)
        #expect(PageLayout.text(lines) == japanese.joined() + "\n" + polish.joined(separator: " "))
    }

    @Test(arguments: [
        ["動物病院", "約束", "割引", "温泉", "辞書"], ["klinika weterynaryjna", "obietnica", "zniżka", "słownik", "sos sojowy"],
        ["図書館", "動物園", "美術館"], ["新幹線の切符", "動物園の入口", "図書館の辞書", "郵便局の窓口"],
    ])
    func everyLineOfListIsSeparate(words: [String]) {
        #expect(PageLayout.text(TextLine.stacked(words, spacing: 40)) == words.joined(separator: "\n"))
    }

    @Test func wrappedWordStaysWholeAmongShortLines() {
        let lines = ["村の祭り", "秋の祭りでは、子どもたちが大きな太", "鼓をたたきながら、夜の町を歩きます", "終わり。", "また来年。"]
        #expect(PageLayout.text(TextLine.stacked(lines, spacing: 30)).contains("大きな太鼓をたたき"))
    }

    @Test func lastCharacterOfIndentedParagraphStaysAtItsEnd() {
        let lines = [TextLine("た", x: 20, y: 50), TextLine("春になると魚がたくさん戻ってきまし", x: 36, y: 20)]
        #expect(PageLayout.text(lines) == "春になると魚がたくさん戻ってきました")
    }

    @Test(arguments: [
        ["7）おとといは朝7時から9時まで練習しま", "8）毎朝10時半に出て、夜7時に帰ります", "9）橋の横の薬局は8時から5時までです"],
        ["1. 切手（きって） – znaczek pocztowy", "2. 封筒（ふうとう） – koperta na listy", "3. 荷物（にもつ） – bagaż, pakunek ii"],
        ["1) お金を払いました。 – I have paid the bill.", "2) 荷物はどこですか。 – Where is my luggage?", "3) ここで待ってください。 – Please wait here."],
    ])
    func numberedItemsAreSeparate(items: [String]) {
        #expect(PageLayout.text(TextLine.stacked(items, spacing: 36)) == items.joined(separator: "\n"))
    }

    @Test func dateAtStartOfLineIsNotListNumber() {
        let lines = ["Der Zug aus Berlin kommt immer erst am", "3. Oktober an, denn vorher fährt keiner"]
        let stacked = TextLine.stacked(lines, spacing: 28, characterSize: Self.SMALL_CHARACTER)
        #expect(PageLayout.text(stacked) == lines.joined(separator: " "))
    }

    @Test func speckDoesNotChangeOrderOfLines() {
        let lines = ["春になると川の水が増えて", "魚がたくさん戻ってくるの", "で、村の人は朝から網を持", "って。"]
        let speck = TextLine(".", x: 100, y: 112, characterSize: CGSize(width: 3, height: 20))
        let text = PageLayout.text(TextLine.stacked(lines, spacing: 36) + [speck])
        #expect(text.filter { $0 != "\n" && $0 != "." } == lines.joined())
    }

    @Test(arguments: [
        [
            "Uczniowie często mylą ją z partykułą", "が, która podkreśla podmiot, a przecież",
            "różnica między nimi jest dość prosta.",
        ],
        [
            "Czasownik 起きる należy do 2. grupy, a czasownik 急ぐ do", "1. grupy, więc formę て tworzymy inaczej, chociaż oba",
            "te czasowniki kończą się podobnie i łatwo je pomylić.",
        ],
    ])
    func lineThatStartsWithJapaneseWordOrOrdinalContinuesSentence(lines: [String]) {
        let stacked = TextLine.stacked(lines, top: 0, spacing: 28, characterSize: Self.NARROW_CHARACTER)
        #expect(PageLayout.text(stacked) == lines.joined(separator: " "))
    }

    @Test func numberedMeaningsBelowTheirTitleAreSeparate() {
        let list = [
            "Słówka z lekcji o poczcie i o wysyłaniu listów:", "1. koperta na list polecony lub zwykły – 封筒",
            "2. znaczek na list polecony lub zwykły – 切手", "3. skrzynka na listy przy drodze lub domu – ポスト",
        ]
        let stacked = TextLine.stacked(list, top: 0, spacing: 28, characterSize: Self.NARROW_CHARACTER)
        #expect(PageLayout.text(stacked) == list.joined(separator: "\n"))
    }
}
