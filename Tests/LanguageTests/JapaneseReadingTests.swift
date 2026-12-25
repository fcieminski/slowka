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

    @Test func systemGivesReadingOfUnknownWord() {
        #expect(JapaneseReading.reading(of: "図書館") == "としょかん")
        #expect(JapaneseReading.reading(of: "古い辞書") == "ふるいじしょ")
        #expect(JapaneseReading.reading(of: "ラーメン") == "らーめん")
    }
}
