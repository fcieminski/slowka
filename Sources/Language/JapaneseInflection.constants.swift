extension JapaneseInflection {
    enum LIMITS {
        static let MAX_STEPS = 8
        static let MAX_FORM_LENGTH = 24
    }
    static let POLITE_PREFIXES: Set<Character> = ["お", "ご", "御"]
}

extension JapaneseHeadword {
    public static let RARE_PRIORITY = 255
    public static let FIRST_NON_LESSON_PRIORITY = 100
}

enum INFLECTION {
    static let GODAN_ROWS = [
        GodanRow(u: "る", a: "ら", i: "り", e: "れ", o: "ろ", te: "って"),
        GodanRow(u: "う", a: "わ", i: "い", e: "え", o: "お", te: "って"),
        GodanRow(u: "つ", a: "た", i: "ち", e: "て", o: "と", te: "って"),
        GodanRow(u: "く", a: "か", i: "き", e: "け", o: "こ", te: "いて"),
        GodanRow(u: "ぐ", a: "が", i: "ぎ", e: "げ", o: "ご", te: "いで"),
        GodanRow(u: "す", a: "さ", i: "し", e: "せ", o: "そ", te: "して"),
        GodanRow(u: "む", a: "ま", i: "み", e: "め", o: "も", te: "んで"),
        GodanRow(u: "ぶ", a: "ば", i: "び", e: "べ", o: "ぼ", te: "んで"),
        GodanRow(u: "ぬ", a: "な", i: "に", e: "ね", o: "の", te: "んで"),
    ]

    static let HELPERS_AFTER_TE: [(te: String, helper: String, shape: WordShape)] = [
        ("て", "いる", .ICHIDAN), ("て", "る", .ICHIDAN), ("て", "おる", .GODAN), ("て", "ある", .GODAN), ("て", "おく", .GODAN),
        ("て", "いく", [.GODAN, .IKU]), ("て", "く", [.GODAN, .IKU]), ("て", "くる", .KURU), ("て", "しまう", .GODAN), ("て", "みる", .ICHIDAN),
        ("て", "くれる", .ICHIDAN), ("て", "くれ", .WHOLE), ("て", "あげる", .ICHIDAN), ("て", "もらう", .GODAN), ("て", "いただく", .GODAN),
        ("て", "頂く", .GODAN), ("て", "くださる", .GODAN), ("て", "下さる", .GODAN), ("て", "ください", .WHOLE), ("て", "下さい", .WHOLE),
        ("て", "いらっしゃる", .GODAN), ("て", "ほしい", .ADJECTIVE), ("て", "欲しい", .ADJECTIVE), ("て", "ない", .ADJECTIVE),
        ("ちゃ", "う", .GODAN), ("ちゃ", "", .WHOLE), ("と", "く", .GODAN),
    ]
    static let VOICED_BY_VOICELESS = ["て": "で", "ちゃ": "じゃ", "と": "ど"]

    static let POLITE_ENDINGS = ["ます", "ました", "ません", "ませんでした", "ましょう", "まして", "ましたら"]

    static let ENDINGS_AFTER_STEM: [(ending: String, shape: WordShape)] = [
        ("たい", .ADJECTIVE), ("たがる", .GODAN), ("やすい", .ADJECTIVE), ("にくい", .ADJECTIVE), ("づらい", .ADJECTIVE),
        ("すぎる", .ICHIDAN), ("過ぎる", .ICHIDAN), ("そう", [.WHOLE, .NA_ADJECTIVE]), ("ながら", .WHOLE), ("なさい", .WHOLE), ("ください", .WHOLE),
        ("つつ", .WHOLE),
    ]

    static let NEGATIVE_ENDINGS: [(ending: String, shape: WordShape)] = [
        ("ない", .ADJECTIVE), ("ないで", .WHOLE), ("ず", .WHOLE), ("ずに", .WHOLE), ("なきゃ", .WHOLE), ("なくちゃ", .WHOLE),
        ("ないでください", .WHOLE), ("ないで下さい", .WHOLE),
    ]

    static let ENDINGS_AFTER_CONDITION: [(ending: String, shape: WordShape)] = [
        ("ならない", .ADJECTIVE), ("なりません", .WHOLE), ("いけない", .ADJECTIVE), ("いけません", .WHOLE),
    ]

    static let ADJECTIVE_ENDINGS: [(ending: String, shape: WordShape)] = [
        ("く", .WHOLE), ("くて", .WHOLE), ("かった", .WHOLE), ("かったら", .WHOLE), ("かったり", .WHOLE), ("ければ", .WHOLE),
        ("さ", .WHOLE), ("そう", [.WHOLE, .NA_ADJECTIVE]), ("さそう", [.WHOLE, .NA_ADJECTIVE]), ("くない", .ADJECTIVE),
        ("くありません", .WHOLE), ("くありませんでした", .WHOLE), ("すぎる", .ICHIDAN), ("過ぎる", .ICHIDAN), ("がる", .GODAN),
    ]

    static let NA_ADJECTIVE_ENDINGS: [(ending: String, shape: WordShape)] = [
        ("な", .WHOLE), ("に", .WHOLE), ("で", .WHOLE), ("だ", .WHOLE), ("だった", .WHOLE), ("です", .WHOLE), ("でした", .WHOLE),
        ("なら", .WHOLE), ("だろう", .WHOLE), ("でしょう", .WHOLE), ("ではない", .ADJECTIVE), ("じゃない", .ADJECTIVE),
        ("ではありません", .WHOLE), ("じゃありません", .WHOLE), ("ではありませんでした", .WHOLE), ("じゃありませんでした", .WHOLE),
    ]

    static let IRREGULAR_RULES = [
        InflectionRule("し", "する", [.WHOLE, .STEM, .NEGATIVE_STEM], .SURU),
        InflectionRule("せ", "する", .NEGATIVE_STEM, .SURU),
        InflectionRule("して", "する", [.WHOLE, .TE], .SURU),
        InflectionRule("しよう", "する", .WHOLE, .SURU),
        InflectionRule("しろ", "する", .WHOLE, .SURU),
        InflectionRule("せよ", "する", .WHOLE, .SURU),
        InflectionRule("される", "する", .ICHIDAN, .SURU),
        InflectionRule("させる", "する", .ICHIDAN, .SURU),
        InflectionRule("できる", "する", .ICHIDAN, .SURU),
        InflectionRule("出来る", "する", .ICHIDAN, .SURU),
        InflectionRule("する", "", .SURU, .SURU_NOUN),
        InflectionRule("き", "くる", [.WHOLE, .STEM], .KURU),
        InflectionRule("こ", "くる", .NEGATIVE_STEM, .KURU),
        InflectionRule("来", "来る", [.WHOLE, .STEM, .NEGATIVE_STEM], .KURU),
        InflectionRule("きて", "くる", [.WHOLE, .TE], .KURU),
        InflectionRule("来て", "来る", [.WHOLE, .TE], .KURU),
        InflectionRule("こよう", "くる", .WHOLE, .KURU),
        InflectionRule("来よう", "来る", .WHOLE, .KURU),
        InflectionRule("これる", "くる", .ICHIDAN, .KURU),
        InflectionRule("来れる", "来る", .ICHIDAN, .KURU),
        InflectionRule("こい", "くる", .WHOLE, .KURU),
        InflectionRule("来い", "来る", .WHOLE, .KURU),
        InflectionRule("い", "る", [.WHOLE, .STEM], .ARU),
        InflectionRule("でした", "です", .WHOLE, .COPULA),
        InflectionRule("でしょう", "です", .WHOLE, .COPULA),
        InflectionRule("だった", "です", .WHOLE, .COPULA),
        InflectionRule("だった", "だ", .WHOLE, .COPULA),
        InflectionRule("だろう", "だ", .WHOLE, .COPULA),
    ]

    static let PAST_RULES = [
        InflectionRule("た", "て", .WHOLE, .TE), InflectionRule("たら", "て", .WHOLE, .TE), InflectionRule("たり", "て", .WHOLE, .TE),
        InflectionRule("んだ", "んで", .WHOLE, .TE), InflectionRule("んだら", "んで", .WHOLE, .TE),
        InflectionRule("んだり", "んで", .WHOLE, .TE),
        InflectionRule("いだ", "いで", .WHOLE, .TE), InflectionRule("いだら", "いで", .WHOLE, .TE),
        InflectionRule("いだり", "いで", .WHOLE, .TE),
    ]

    static let ICHIDAN_RULES = [
        InflectionRule("す", "せる", .GODAN, .ICHIDAN),
        InflectionRule("", "る", [.WHOLE, .STEM, .NEGATIVE_STEM], .ICHIDAN),
        InflectionRule("て", "る", [.WHOLE, .TE], .ICHIDAN),
        InflectionRule("れば", "る", .WHOLE, [.ICHIDAN, .SURU, .KURU]),
        InflectionRule("よう", "る", .WHOLE, .ICHIDAN),
        InflectionRule("ろ", "る", .WHOLE, .ICHIDAN),
        InflectionRule("られる", "", .ICHIDAN, .NEGATIVE_STEM),
        InflectionRule("させる", "", .ICHIDAN, .NEGATIVE_STEM),
        InflectionRule("れる", "る", .ICHIDAN, .ICHIDAN),
    ]

    static let SHAPES_BY_PART_OF_SPEECH: [(name: String, shape: WordShape)] = [
        ("Godan verb - Iku/Yuku", [.GODAN, .IKU]),
        ("Godan verb - -aru", [.GODAN, .ARU]),
        ("Godan verb", .GODAN),
        ("Ichidan verb", .ICHIDAN),
        ("Kuru verb", .KURU),
        ("suru verb", .SURU),
        (SURU.NOUN_PART_OF_SPEECH, .SURU_NOUN),
        ("adjective (keiyoushi)", .ADJECTIVE),
        ("auxiliary adjective", .ADJECTIVE),
        ("adjectival nouns or quasi-adjectives", .NA_ADJECTIVE),
        ("copula", .COPULA),
    ]
}
