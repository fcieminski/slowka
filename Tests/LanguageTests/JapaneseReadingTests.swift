import Language
import Testing

struct JapaneseReadingTests {
    @Test(arguments: [
        ("食べる", "たべる", "[食|た]べる"), ("お茶", "おちゃ", "お[茶|ちゃ]"), ("引き出し", "ひきだし", "[引|ひ]き[出|だ]し"),
        ("気に入る", "きにいる", "[気|き]に[入|い]る"),
        ("買い物", "かいもの", "[買|か]い[物|もの]"), ("今日", "きょう", "[今日|きょう]"), ("ラーメン", "ラーメン", "ラーメン"), ("消しゴム", "けしゴム", "[消|け]しゴム"),
    ])
    func furiganaIsPlacedOnlyAboveKanji(headword: String, reading: String, expected: String) {
        let segments = JapaneseReading.ruby(headword: headword, reading: reading)
        #expect(segments.map { $0.ruby.isEmpty ? $0.base : "[\($0.base)|\($0.ruby)]" }.joined() == expected)
    }

    @Test(.timeLimit(.minutes(1))) func wordWithManyPossibleReadingsIsSolvedQuickly() {
        let headword = String(repeating: "漢あ", count: 50)
        let segments = JapaneseReading.ruby(headword: headword, reading: String(repeating: "あ", count: 150))
        #expect(segments.map(\.base).joined() == headword)
        #expect(segments.filter { !$0.ruby.isEmpty }.map(\.ruby) == Array(repeating: "ああ", count: 50))
    }

    @Test(arguments: [("漢字", ""), ("かな", "かな"), ("", "かな"), ("食べる", "のむ"), ("ー", "ー")])
    func readingThatDoesNotFitLeavesWordWhole(headword: String, reading: String) {
        #expect(JapaneseReading.ruby(headword: headword, reading: reading).map(\.base) == [headword])
    }

    @Test func systemGivesReadingOfUnknownWord() {
        #expect(JapaneseReading.reading(of: "図書館") == "としょかん")
        #expect(JapaneseReading.reading(of: "古い辞書") == "ふるいじしょ")
        #expect(JapaneseReading.reading(of: "ラーメン") == "らーめん")
        #expect(JapaneseReading.reading(of: "龘") == "")
    }
}
