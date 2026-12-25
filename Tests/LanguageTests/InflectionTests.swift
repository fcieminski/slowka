import Testing

@testable import Language

struct InflectionTests {
    @Test(arguments: [
        ("行かされた", "行く"), ("行かされたくなかった", "行く"), ("行った", "行く"), ("食べられなかった", "食べる"), ("食べさせられていました", "食べる"),
        ("見つけました", "見つける"), ("読んでいる", "読む"), ("泳いだ", "泳ぐ"), ("書ける", "書く"), ("書け", "書く"), ("待とう", "待つ"), ("買わない", "買う"),
        ("話しちゃった", "話す"), ("帰らなければ", "帰る"), ("高くなかった", "高い"), ("高すぎる", "高い"), ("静かだった", "静か"),
        ("した", "する"), ("来なかった", "来る"), ("きて", "くる"), ("よかった", "いい"), ("ありません", "ある"), ("ください", "くださる"),
        ("いらっしゃいます", "いらっしゃる"), ("でした", "です"), ("くれた", "くれる"), ("お仕事", "仕事"),
        ("お待ちください", "待つ"), ("連れてって", "連れる"), ("行かなければなりません", "行く"), ("行か", "行く"),
    ])
    func inflectedFormLeadsFirstToItsHeadword(form: String, headword: String) {
        #expect(HEADWORDS.inflection.baseForms(of: form).first?.text == headword)
    }

    @Test func suruVerbLeadsToItsNoun() {
        #expect(HEADWORDS.inflection.baseForms(of: "勉強している").map(\.text).contains("勉強"))
    }

    @Test(arguments: ["本ます", "食べんだ", "図書館た", "ねこ", "あるか"])
    func endingOfAnotherPartOfSpeechGivesNoHeadword(form: String) {
        #expect(HEADWORDS.inflection.baseForms(of: form).isEmpty)
    }

    @Test func commonHeadwordComesBeforeRareOne() {
        let inflection = HEADWORDS.inflection(["話す": ["Godan verb with 'su' ending"], "話せる": ["Ichidan verb"]]) {
            $0 == "話せる" ? 999 : 5
        }
        #expect(inflection.baseForms(of: "話せない").map(\.text) == ["話す", "話せる"])
    }
}
