import Foundation
import WordModel

extension WordBuilder {
    enum LIMITS {
        static let MAX_SELECTION_LENGTH = 600
        static let MAX_SENTENCE_LENGTH = 300
        static let MAX_SENSES = 3
    }

    static let CHARACTER_KINDS: [@Sendable (Unicode.Scalar) -> Bool] = [
        Script.isKanji,
        Script.isHiragana,
        Script.isKatakana,
        { $0.properties.isAlphabetic && !Script.isKanji($0) && !Script.isKana($0) },
        { $0.properties.numericType != nil && !Script.isKanji($0) },
    ]
}

extension SentenceFurigana {
    static let COUNTERS_READ_DEPENDING_ON_NUMBER: Set<String> = [
        "分", "本", "匹", "杯", "階", "軒", "足", "歳", "才", "日", "羽", "分間", "本目", "匹目", "杯目", "日間", "階建て",
    ]

    enum PATTERNS {
        nonisolated(unsafe) static let NUMBER_BEFORE = /[\d何]\s*$/
        nonisolated(unsafe) static let WRITTEN_DIGIT = /[0-9０-９]/
        nonisolated(unsafe) static let CAUSATIVE_OF_COME = /来(?=さ[せす])/
    }
}

extension TextCleaner {
    static let EDGE_CHARACTERS = CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters).union(.symbols)
    static let INVISIBLE_SCALARS: Set<Unicode.Scalar> = ["\0", "\u{200B}", "\u{2060}", "\u{FEFF}"]
    static let SOFT_HYPHEN = "\u{AD}"
    static let RADICAL_SCALARS: ClosedRange<UInt32> = 0x2E80...0x2FDF
    static let KANJI_BY_RADICAL: [Character: Character] = [
        "⻑": "長", "⻘": "青", "⻄": "西", "⺠": "民", "⻭": "歯", "⻩": "黄", "⻨": "麦", "⻤": "鬼", "⼾": "戸", "⻯": "竜", "⻫": "斉", "⻁": "虎",
        "⻲": "亀", "⺒": "巳", "⿊": "黒", "⻝": "食",
    ]

    enum PATTERNS {
        nonisolated(unsafe) static let LIST_MARK =
            /^\s*(?:[（(]?(?:\d{1,2}|[a-zA-Z])[)）]|\d{1,2}．|\d{1,2}\.\s+(?=[\p{Lu}\p{Lo}])|[①-⑳•●■▪‣])\s*/
        nonisolated(unsafe) static let FOOTNOTE_MARK = /\[\d{1,3}\]/
        nonisolated(unsafe) static let SPACES = /[ \t\u{00A0}]+/
    }
}

extension JapaneseEntries {
    static let OBJECT_PARTICLE = "を"
}

extension InflectedFormCheck {
    static let KANA_ENDINGS = ["て", "で", "た", "だ", "う", "ば", "ます", "ません", "ない", "たい", "なさい"]
    static let KANJI_ENDINGS = ["て", "で", "た", "だ", "く", "ない"]
    static let TE_ENDINGS = ["て", "で"]
    static let HELPER_VERB_AFTER_TE =
        "^\\s*(います|いまし|いる(?!か)|いた([^ぁ-ん]|[らのとがけか]|$)|(ください|下さい)(?!まし)|しま(い|っ|う(?!ま))|おき(ま|たい)|おいて)"
    static let WORDS_AFTER_PREDICATE =
        "^\\s*("
        + [
            "$", "[。、！？!?」）…]", "[ねよなし]([。、！？!?ぁあぇえね]|$)", "と([き思言聞感知は]|い[うっい]|おも)", "との", "って", "そう",
            "の([でにはかをもが。？?]|$)", "ん", "から(?!あげ|揚|くり)", "けど", "けれど", "が、", "ら(?!くがき)",
            "か([^ぁ-ん]|も|どう|わから|な[。？?あぁ]|$)", "よう[にだで]", "みたい", "だろう", "でしょう", "ばかり", "ため", "為", "あと", "後", "時",
            "場合", "瞬間",
        ].joined(separator: "|") + ")"
}
