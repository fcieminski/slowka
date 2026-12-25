import Testing

@testable import Language

struct WordFinderTests {
    private func split(_ text: String) -> [String] { HEADWORDS.finder.words(in: text).map { String(text[$0]) } }

    @Test(arguments: [
        ("東京に行く", ["東京", "に", "行く"]), ("図書館で本を読んでいました。", ["図書館", "で", "本", "を", "読んでいました"]),
        ("時計を見つけました", ["時計", "を", "見つけました"]), ("レオナルド・ダ・ヴィンチの本", ["レオナルド・ダ・ヴィンチ", "の", "本"]),
        ("これが気に入りました。", ["これ", "が", "気に入りました"]),
        ("もう遅いからもう帰る", ["もう", "遅い", "から", "もう", "帰る"]), ("本があるか見ます", ["本", "が", "ある", "か", "見ます"]),
        ("辻\u{E0100}さんは本を読む", ["辻\u{E0100}", "さん", "は", "本", "を", "読む"]),
        ("雨でも行く", ["雨", "でも", "行く"]), ("仕方がない。", ["仕方がない"]), ("行かなければなりません", ["行かなければなりません"]),
        ("ザモシチのカメラ", ["ザモシチ", "の", "カメラ"]), ("カメラ＝カメラ", ["カメラ", "カメラ"]), ("𠮷野家に行く😀。", ["𠮷野家", "に", "行く"]),
        ("COVID-19 kosztował 1,500 zł 23.12.2026.", ["COVID-19", "kosztował", "1,500", "zł", "23.12.2026"]),
        ("I don't know well-known people.", ["I", "don't", "know", "well-known", "people"]),
        ("‘Tak’ – powiedział.", ["Tak", "powiedział"]),
    ])
    func textIsSplitIntoWordsWithTheirInflection(text: String, expected: [String]) {
        #expect(split(text) == expected)
    }

    @Test(arguments: [("昨日、見つけました。", "見つけました"), ("大きな図書館へ", "図書館"), ("we don't go", "don't")])
    func everyCharacterPointsToTheWholeWord(text: String, word: String) throws {
        let range = try #require(text.range(of: word))
        for index in text[range].indices { #expect(HEADWORDS.finder.word(in: text, at: index) == range) }
    }

    @Test func spaceFullStopAndEndOfTextAreNotWords() {
        let text = "Tak. Nie"
        #expect(HEADWORDS.finder.word(in: text, at: text.firstIndex(of: ".")!) == nil)
        #expect(HEADWORDS.finder.word(in: text, at: text.firstIndex(of: " ")!) == nil)
        #expect(HEADWORDS.finder.word(in: text, at: text.endIndex) == nil)
    }

    @Test(.timeLimit(.minutes(1)))
    func longTextWithoutFullStopIsSplitQuickly() throws {
        let text = String(repeating: "図書館で本を読んでいました", count: 3000)
        let middle = text.index(text.startIndex, offsetBy: 13 * 1500)
        #expect(HEADWORDS.finder.word(in: text, at: middle).map { String(text[$0]) } == "図書館")
        #expect(HEADWORDS.finder.words(in: "").isEmpty)
    }

    @Test func particlesAreNotOfferedForSaving() {
        #expect(["を", "に", "です", "から"].allSatisfy(WordFinder.isJapaneseParticle))
        #expect(!["時計", "これ", "行く", "a"].contains(where: WordFinder.isJapaneseParticle))
    }
}
