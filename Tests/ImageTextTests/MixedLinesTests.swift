import AppKit
import Testing

@testable import ImageText

struct MixedLinesTests {
    private static let CHARACTER_SIZE = CGSize(width: 10, height: 20)

    private func page(_ lines: [String], font: String = "Helvetica") async throws -> ImagePage {
        let blocks = lines.enumerated().map {
            Sheet.Block(text: $1, area: CGRect(x: 40, y: 30 + $0 * 80, width: 1000, height: 60), size: 32, font: font)
        }
        return try await READER.read(Sheet(size: CGSize(width: 1080, height: 40 + lines.count * 80), blocks: blocks).draw())
    }

    private func text(_ lines: [String], font: String = "Helvetica") async throws -> String {
        try await page(lines, font: font).text.replacing("\n", with: " ")
    }

    private func line(_ text: String) -> TextLine { TextLine(text, characterSize: Self.CHARACTER_SIZE) }

    @Test(arguments: ["Helvetica", "TimesNewRomanPSMT", "HiraginoSans-W3"]) func bothScriptsAreRead(font: String) async throws {
        let lines = [
            "Czasownik 食べる należy do drugiej grupy.", "The word 図書館 means library.", "Dziś pada śnieg (雪), więc noś płaszcz.",
        ]
        #expect(try await text(lines, font: font) == lines.joined(separator: " "))
    }

    @Test(arguments: [
        "Czasownik 食べる należy do drugiej grupy.", "The word 図書館 means library.", "Np.: 机の上に本があります。 = Na biurku jest książka.",
        "コーヒーに砂糖を入れる。 – I put sugar in my coffee.", "Instagramに写真を上げた。", "New Yorkへ行きたい。",
    ])
    func clickHitsJapaneseCharacters(line: String) async throws {
        let page = try await page([line])
        let font = NSFont(name: "Helvetica", size: 32)!
        func width(_ text: Substring) -> CGFloat { (String(text) as NSString).size(withAttributes: [.font: font]).width }
        for index in line.indices where line[index].isUnspaced {
            let middle = 40 + (width(line[..<index]) + width(line[...index])) / 2
            #expect(page.character(at: middle, 48) == line[index], "\(line[...index])")
        }
    }

    @Test(arguments: [
        ("お腹が空いた。- Jestem gtodny", "       - Jestem głodny", "お腹が空いた。- Jestem głodny"),
        ("寝ます。（ide spad）", "    (idę spać)", "寝ます。（idę spać）"),
        ("歩きます。 =Ittakes ten", "      =It takes ten", "歩きます。 =It takes ten"), ("Shinkansenは速い", "Shinkanser", "Shinkansenは速い"),
        ("PlayStationで遊ぶ。", "Play Station", "PlayStationで遊ぶ。"),
        ("猫 zamiast", "  J zamias", "猫 zamiast"), ("私 ia", "  ja", "私 ja"), ("猫 iye w", "  żyć w", "猫 żyć w"),
        ("馬と猫。 kon i kod", "     koń i kot", "馬と猫。 koń i kod"), ("猫です。 po japonisku", "     po japońsku", "猫です。 po japonisku"),
    ])
    func latinReadingRestoresOnlyMissingLetters(japanese: String, latin: String, expected: String) {
        func japaneseFrames(_ line: TextLine) -> [CGRect] { zip(line.characters, line.frames).filter(\.0.isUnspaced).map(\.1) }
        let original = line(japanese)
        let completed = MixedLines.withMissingLetters(original, from: [line(latin)])
        #expect(completed.text == expected)
        #expect(completed.characters.count == completed.frames.count)
        #expect(japaneseFrames(completed) == japaneseFrames(original))
    }

    @Test(arguments: [
        ("Zapytaj kolegę: 趣味は何ですか。", "Zapytaj"), ("Volkswagenを買いました。", "Volkswagen"),
        ("Odpowiedz na pytanie: 何時に起きますか。", "Odpowiedz na pytanie"),
    ])
    func latinWordsBesideJapaneseOnesStay(line: String, words: String) async throws {
        for font in ["Helvetica", "TrebuchetMS", "Optima-Regular", "Verdana", "GillSans"] {
            #expect(try await text([line], font: font).contains(words), "\(font)")
        }
    }

    @Test func polishLettersComeFromTheSameLine() async throws {
        let read = try await text(["歯を磨いてから寝る。 (Myję zęby i idę spać.)", "鍵をなくしました。 (Zgubiłem klucze.)"])
        #expect(read.contains("idę spać"), "\(read)")
        #expect(read.contains("Zgubiłem klucze"), "\(read)")
    }

    @Test func marksAroundJapaneseWordsStay() async throws {
        let lines = ["• Lekcja 3 — strona 48", "Umiem C++ i trochę 日本語."]
        #expect(try await text(lines) == lines.joined(separator: " "))
    }

    @Test(arguments: [
        ("Umiem C++ dobrze", "Umiem Ctナ dobrze"), ("napisz „też” tutaj", "napisz っtez” tutaj"), ("dom — house", "dom ー house"),
        ("□ kupić chleb", "ロ kupic chleb"),
        ("WIĘC DROŻDŻÓWKI SĄ", "WIEC DROZDえOWKI SA"), ("x = -b + 2a", "メ=-b + 2a"), ("znaczy „też”", "znaczy っ,tez”"),
    ])
    func latinLineWithoutJapaneseWordsStays(latin: String, japanese: String) {
        #expect(LineMerger.merged(latin: line(latin), japanese: line(japanese)).text == latin)
    }

    @Test(arguments: [
        ("Czasownik     należy do", "Czasownik 食べる nalezy do", [], "Czasownik 食べる należy do"),
        ("Czasownik należy do", "Czasownik 食べる nalezy do", [], "Czasownik należy do"),
        ("Lekcja     druga", "Lekcja 食べる druga", [CGRect(x: 70, y: 0, width: 30, height: 20)], "Lekcja druga"),
        ("kwiat – ", "kwiat ー 花", [], "kwiat – 花"),
    ])
    func missingJapaneseWordFillsOnlyFreePlace(latin: String, japanese: String, otherLines: [CGRect], expected: String) {
        #expect(LineMerger.merged(latin: line(latin), japanese: line(japanese), otherLines: otherLines).text == expected)
    }

    @Test(arguments: [
        ("Czasownik ik ‹\" odmieniamy tak", "Czasownik 泳ぐ odmieniamy tak", "Czasownik 泳ぐ odmieniamy tak"),
        ("that TERE (homework) is", "that 宿題 （homework） is", "that 宿題 (homework) is"),
        ("Partykuła D łączy dwa", "Partykuta のJaczy dwa", "Partykuła の łączy dwa"),
        ("2. #J (3]<})-koperta", "2.封筒（ふうとう）-koperta", "2.封筒(ふうとう)-koperta"),
        ("brakuje słowa J-<-.", "brakuje stowa コーヒー・", "brakuje słowa コーヒー."),
    ])
    func misreadJapaneseWordIsReplaced(latin: String, japanese: String, expected: String) {
        #expect(LineMerger.merged(latin: line(latin), japanese: line(japanese)).text == expected)
    }
}
