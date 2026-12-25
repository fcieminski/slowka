@testable import Language

enum HEADWORDS {
    private static let NOUN: Set = ["noun (common) (futsuumeishi)"]
    private static let SURU_NOUN: Set = ["noun (common) (futsuumeishi)", "noun or participle which takes the aux. verb suru"]
    private static let NA_ADJECTIVE: Set = ["adjectival nouns or quasi-adjectives (keiyodoshi)"]
    private static let ADJECTIVE: Set = ["adjective (keiyoushi)"]
    private static let ICHIDAN: Set = ["Ichidan verb", "transitive verb"]
    private static let SURU: Set = ["suru verb - included"]
    private static let KURU: Set = ["Kuru verb - special class"]
    private static let IKU: Set = ["Godan verb - Iku/Yuku special class"]
    private static let ARU: Set = ["Godan verb - -aru special class"]
    private static let ADVERB: Set = ["adverb (fukushi)"]
    private static func godan(_ ending: String) -> Set<String> { ["Godan verb with '\(ending)' ending"] }

    static let PARTS_OF_SPEECH: [String: Set<String>] = [
        "行く": IKU, "来る": KURU, "くる": KURU, "する": SURU, "くださる": ARU, "いらっしゃる": ARU,
        "食べる": ICHIDAN, "見つける": ICHIDAN, "見る": ICHIDAN, "くれる": ICHIDAN, "いる": ICHIDAN, "連れる": ICHIDAN, "出かける": ICHIDAN,
        "読む": godan("mu"), "話す": godan("su"), "泳ぐ": godan("gu"), "書く": godan("ku"), "待つ": godan("tsu"), "買う": godan("u"),
        "入る": godan("ru"), "帰る": godan("ru"), "ある": ["Godan verb with 'ru' ending (irregular verb)"], "気に入る": godan("ru"),
        "高い": ADJECTIVE, "いい": ADJECTIVE, "よい": ADJECTIVE, "暑い": ADJECTIVE,
        "静か": NA_ADJECTIVE, "勉強": SURU_NOUN, "です": ["copula"], "だ": ["copula"],
        "図書館": NOUN, "図書": NOUN, "東京": NOUN, "本": NOUN, "時計": NOUN, "仕事": SURU_NOUN, "辞書": NOUN, "レオナルド・ダ・ヴィンチ": NOUN,
        "今日": NOUN, "明日": NOUN, "とても": ADVERB, "もう": ADVERB, "遅い": ADJECTIVE, "からむ": godan("mu"), "歩く": godan("ku"),
        "あるく": godan("ku"),
        "雨": NOUN, "カメラ": NOUN, "𠮷野家": NOUN, "仕方": NOUN, "ない": ["auxiliary adjective"],
    ]

    static let inflection = inflection(PARTS_OF_SPEECH) { $0.hasSuffix("られる") ? 999 : 0 }

    static func inflection(_ partsOfSpeech: [String: Set<String>], priority: @escaping @Sendable (String) -> Int)
        -> JapaneseInflection
    {
        JapaneseInflection { form in
            partsOfSpeech[form].map { [JapaneseHeadword(id: 0, partsOfSpeech: Array($0), priority: priority(form))] } ?? []
        }
    }

    static let finder = WordFinder { PARTS_OF_SPEECH[$0] != nil || !inflection.baseForms(of: $0).isEmpty }
}
