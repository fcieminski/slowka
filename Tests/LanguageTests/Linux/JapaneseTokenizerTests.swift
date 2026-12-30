import Testing

@testable import Language

struct JapaneseTokenizerTests {
    private func readings(_ text: String) -> [String] {
        JapaneseTokenizer.tokens(in: text).map { "\(text[$0.range])|\($0.reading)" }
    }

    @Test func tokensKeepTheirPlaceInText() {
        #expect(readings("本を 読む。") == ["本|ほん", "を|を", "読む|よむ", "。|。"])
        #expect(readings("😀 𠮷野家").joined().contains("𠮷"))
        #expect(readings("ラーメン") == ["ラーメン|らーめん"])
        #expect(readings("").isEmpty)
        #expect(readings(" \n　").allSatisfy { $0 == "　|　" })
    }

    @Test func commonWordsInHiraganaAreRecognized() {
        #expect(readings("はいしゃにいきました").first == "はいしゃ|はいしゃ")
        #expect(readings("ははははなや").contains("はなや|はなや"))
    }

    @Test func kanjiWithoutReadingIsReadAsWritten() {
        #expect(readings("龘") == ["龘|龘"])
    }

    @Test(arguments: [
        ("事故で２１人がけがをした。", ["２１|２１", "人|にん"]), ("２０２４年です。", ["２０２４|２０２４", "年|ねん"]),
        ("値段は1.5倍だ。", ["1.5|1.5", "倍|ばい"]), ("１，０００円です。", ["１，０００|１，０００", "円|えん"]),
        ("3、4人です。", ["3|3", "、|、", "4|4"]), ("二十人です。", ["二|に", "十|じゅう"]),
    ])
    func numberIsOneToken(text: String, expected: [String]) {
        #expect(readings(text).split(separator: expected, maxSplits: 1, omittingEmptySubsequences: false).count == 2)
    }

    @Test(arguments: [15_999, 16_000, 65_532, 65_533, 65_535, 65_536, 200_000])
    func wordsAreFoundAroundGapLongerThanMeCabCanCount(_ length: Int) {
        let gap = String(repeating: " ", count: length)
        #expect(readings("\(gap)本龘") == ["本|ほん", "龘|龘"])
        #expect(readings("本\(gap)龘") == ["本|ほん", "龘|龘"])
    }

    @Test func manyThreadsCanSplitTextAtOnce() async {
        let expected = readings("図書館で本を読んでいました")
        await withTaskGroup(of: [String].self) { group in
            for _ in 0..<200 { group.addTask { readings("図書館で本を読んでいました") } }
            for await answer in group { #expect(answer == expected) }
        }
    }
}
