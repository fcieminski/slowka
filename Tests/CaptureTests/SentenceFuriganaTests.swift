import Lexicon
import TestSupport
import Testing
import WordModel

@testable import Capture

@Suite(.enabled(if: TestDictionary.IS_BUILT, "\(TestDictionary.HOW_TO_BUILD)"))
struct SentenceFuriganaTests {
    private let builder: WordBuilder

    init() throws { builder = WordBuilder(lexicon: try Lexicon(path: TestDictionary.PATH), userLanguages: ["ja", "en", "pl"]) }

    private func written(_ word: Word) -> String {
        builder.sentencePieces(of: word)
            .map { piece in
                let text = piece.segments.map { $0.ruby.isEmpty ? $0.base : "\($0.base)(\($0.ruby))" }.joined()
                return piece.isWord ? "<\(text)>" : text
            }
            .joined()
    }

    @Test(arguments: [
        "昨日(きのう)、図書館(としょかん)で本(ほん)を借(か)りました。", "友達(ともだち)と一緒(いっしょ)に映画(えいが)を見(み)に行(い)きました。",
        "牛乳(ぎゅうにゅう)を買(か)って来(き)てください。", "彼(かれ)は来(こ)ないと言(い)っていました。", "お母(かあ)さんはお元気(げんき)ですか。",
        "犬(いぬ)が走(はし)り回(まわ)っている。", "これは何(なん)ですか。", "何(なに)を食(た)べますか。", "英語(えいご)で何(なん)と言(い)いますか。",
        "デパートは何時(なんじ)までですか。", "一日(いちにち)では読(よ)めません。", "４月(しがつ)一日(ついたち)から", "私(わたし)の後(あと)について",
        "十分(じゅっぷん)後(ご)に出発(しゅっぱつ)します。", "3人(さんにん)家族(かぞく)です。", "10時(じゅうじ)30分(さんじゅっぷん)から37分", "コーヒーをください。",
        "教室(きょうしつ)に37人(にん)います。", "水(みず)を5杯飲(の)みました。", "10分間待(ま)つ。", "5名(めい)です。", "牛(うし)が10頭(とう)いる。",
        "薬(くすり)は1日(いちにち)に3回(さんかい)飲(の)みます。", "4月(しがつ)1日(ついたち)に行(い)きます。", "2026年(ねん)に",
        "何分(なんぷん)かかりますか。", "何時(なんじ)ごろ起(お)きますか。", "何(なん)週間(しゅうかん)休(やす)みましたか。", "何(なに)食(た)べる？",
        "三浦(みうら)さん", "一生(いっしょう)けんめい", "〆切(しめきり)です。", "御客様(おきゃくさま)", "受付(うけつ)けはどこですか。", "お腹空いた。",
        "イリノイ州(しゅう)", "持(も)って来(こ)させる。", "彼(かれ)の方(ほう)が背(せ)が高(たか)い。",
    ])
    func kanjiInSentenceHaveReadings(expected: String) {
        let sentence = expected.replacing(/\([^)]*\)/, with: "")
        #expect(written(Word(language: "ja", headword: "〓", sentence: sentence)) == expected)
    }

    @Test func savedReadingOfWordIsUsedInItsSentence() {
        let word = Word(language: "ja", headword: "辛い", reading: "つらい", surface: "辛かった", sentence: "昨日は辛かった。")
        #expect(written(word) == "昨日(きのう)は<辛(つら)かった>。")
        let unknown = Word(language: "ja", headword: "図書館", sentence: "図書館員です。")
        #expect(written(unknown) == "<図書館(としょかん)>員(いん)です。")
    }

    @Test(arguments: [
        (Word(language: "ja", headword: "日本", reading: "にほん", sentence: "日本人です。"), "<日本(にほん)>人(じん)です。"),
        (Word(language: "ja", headword: "日本", reading: "にっぽん", sentence: "日本人です。"), "<日本(にっぽん)>人です。"),
        (Word(language: "ja", headword: "曜日", reading: "ようび", sentence: "日曜日に行く。"), "日(にち)<曜日(ようび)>に行(い)く。"),
    ])
    func restOfLongerWordKeepsItsReading(word: Word, expected: String) {
        #expect(written(word) == expected)
    }

    @Test(.timeLimit(.minutes(1))) func longTextIsSplitOnce() {
        let sentence = String(repeating: "図書館で本を借りて、友達と読みました。", count: 150)
        let word = Word(language: "ja", headword: "本", reading: "ほん", sentence: sentence)
        #expect(builder.sentencePieces(of: word).count { $0.isWord } == 150)
    }

    @Test func otherLanguagesHaveNoFurigana() {
        let word = Word(language: "en", headword: "library", sentence: "The library (図書館) is closed.")
        #expect(written(word) == "The <library> (図書館) is closed.")
        #expect(builder.sentencePieces(of: Word(language: "ja", headword: "本")).isEmpty)
    }
}
