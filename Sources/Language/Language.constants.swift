import Foundation
import WordModel

enum MARKS {
    static let FULL_WIDTH_TERMINATORS: Set<Character> = ["。", "！", "？", "｡"]
    static let HALF_WIDTH_TERMINATORS: Set<Character> = [".", "!", "?", ELLIPSIS]
    static let TERMINATORS = FULL_WIDTH_TERMINATORS.union(HALF_WIDTH_TERMINATORS)
    static let CLOSING: Set<Character> = ["」", "』", "）", "】", "”", "“", "’", "\"", "'", "»", "«", ")", "]"]
    static let CLOSING_BY_OPENING: [Character: Set<Character>] = [
        "「": ["」"], "『": ["』"], "（": ["）"], "【": ["】"], "(": [")"], "[": ["]"], "„": ["”", "“"], "“": ["”"], "«": ["»"],
        "»": ["«"],
    ]
    static let OPENING_QUOTES: Set<Character> = ["「", "『", "„", "“", "«", "»"]
    static let JAPANESE_OPENING_QUOTES: Set<Character> = ["「", "『"]
    static let JAPANESE_BRACKETS: Set<Character> = ["「", "」", "『", "』", "（", "）", "【", "】"]
    static let JAPANESE_COMMA: Character = "、"
    static let JAPANESE_COMMAS: Set<Character> = [JAPANESE_COMMA, "，"]
    static let COMMAS = JAPANESE_COMMAS.union([","])
    static let APOSTROPHES: Set<Character> = ["'", "’"]
    static let HYPHENS: Set<Character> = ["-", "‐", "\u{AD}"]
    static let ELLIPSIS: Character = "…"
}

enum ABBREVIATIONS {
    static let COMMON: Set<String> = [
        "np", "m.in", "tzn", "tj", "tzw", "ok", "por", "zob", "ul", "al", "pl", "nr", "Nr", "str", "godz", "tys", "proc", "tel",
        "dr", "Dr", "hab", "mgr", "inż", "prof", "Prof", "św", "Św", "ks", "Ks", "gen", "kpt", "hr", "p", "im", "pt", "tłum",
        "wyd", "rozdz", "ust",
        "Mr", "Mrs", "Ms", "St", "Mt", "Rev", "vs", "e.g", "i.e", "Fig", "fig",
        "z", "z.B", "d.h", "u.a", "bzw", "ca", "Str", "p.ej", "Sr", "Sra", "Srta", "Ud", "Uds", "Mme", "Mlle",
    ]
    static let AFTER_YEAR_OR_CENTURY: Set<String> = ["r", "w"]
}

enum PARTICLES {
    static let TOPIC = "は"
    static let POSSESSIVE = "の"
    static let SEPARATE: Set<String> = ["を", "が", TOPIC, "です", "でしょう"]
    static let ATTACHED: Set<String> = [POSSESSIVE, "に", "で", "と", "も", "へ", "だ", "だった", "でした", "だろう"]
    static let FOLLOWING: Set<String> = ["から", "より", "まで", "だけ", "しか", "な"]
    static let VERB_ENDINGS: Set<String> = ["ます", "まし", "ませ", "て", "られ"]
    static let NOT_OFFERED_FOR_SAVING: Set<String> = [
        "は", "が", "を", "に", "へ", "で", "と", "の", "も", "や", "か", "ね", "よ", "な", "わ", "ぞ", "さ", "ん", "し", "お", "ご", "御",
        "から", "まで", "より", "だけ", "しか", "など", "ばかり", "ので", "のに", "けど", "けれど", "って", "ながら", "たり", "でも", "かな", "よね",
        "だ", "だった", "だろう", "です", "でした", "でしょう", "じゃ", "じゃない", "ます", "ました", "ません", "た", "て",
    ]
}

public enum SURU {
    public static let VERB = "する"
    public static let NOUN_PART_OF_SPEECH = "noun or participle which takes the aux. verb suru"
}

extension LanguageDetector {
    enum WEIGHTS {
        static let USER_LANGUAGE = 5.0
        static let KNOWN_WORD = 20.0
    }
    enum MIN_SCORES {
        static let SENTENCE = 0.7
        static let CLEAR_SENTENCE = 0.5
        static let KNOWN_WORDS = 0.7
        static let CHINESE = 0.98
    }
    static let UNSPACED_LANGUAGES = [LANGUAGE_CODES.JAPANESE, LANGUAGE_CODES.CHINESE]
}

extension WordFinder {
    static let WORD_JOINERS: [(characters: Set<Character>, joins: @Sendable (Character) -> Bool)] = [
        (["'", "’", "\u{00AD}"], { $0.isLetter }),
        (["-", "‐", "\u{2011}"], { $0.isLetter || $0.isNumber }),
        (["・", "＝"], { $0.isLetter && $0.isKatakana }),
        ([".", ","], { $0.isNumber }),
    ]
}

extension LineJoiner {
    enum PATTERNS {
        nonisolated(unsafe) static let SPACE_BETWEEN_JAPANESE_WORDS =
            /\p{Hiragana}([ \u{3000}])[\p{Hiragana}\p{Katakana}\p{Han}\p{N}]/
        nonisolated(unsafe) static let SPACE_AFTER_JAPANESE_COMMA = /[、，]([ \u{3000}])/
    }
    static let UNSPACED_MARKS = MARKS.FULL_WIDTH_TERMINATORS.union(MARKS.JAPANESE_BRACKETS)
}

extension SentenceSplitter {
    enum LIMITS {
        static let ABBREVIATION_CONTEXT_IN_CHARACTERS = 60
        static let MAX_WORDS_IN_DATE = 3
    }
    static let WORDS_BEFORE_ORDINAL: Set<String> = [
        "am", "der", "die", "das", "den", "dem", "des", "vom", "zum", "zur", "im", "bis",
    ]
}

extension SentencePart {
    enum BREAKS {
        static let ANYWHERE = MARKS.FULL_WIDTH_TERMINATORS.union(["、", "，", "；", "："])
        static let BEFORE_SPACE = MARKS.HALF_WIDTH_TERMINATORS.union([",", ";", ":", "–", "—"])
    }
    static let ELLIPSIS = String(MARKS.ELLIPSIS)
}

extension JapaneseReading {
    static let VERB_WITH_CHANGING_READING = "来る"
    static let KANA_READ_LIKE_KANJI: Set<Character> = ["ヶ", "ヵ"]
    static let KANA_NEVER_FIRST_IN_READING: Set<Character> = ["ゃ", "ゅ", "ょ", "っ", "ん", "ー", "ぁ", "ぃ", "ぅ", "ぇ", "ぉ"]
}

extension JapaneseSplitter {
    enum LIMITS {
        static let MAX_WORD_LENGTH = 20
        static let MAX_NAME_SCRAP_LENGTH = 3
    }
    static let PHRASES: Set<String> = [
        "について", "によって", "によると", "にとって", "に対して", "に関して", "に関する", "において", "として", "という",
        "ので", "のに", "だから", "だけど", "だって", "だが", "ところが", "ところで", "それで", "それでは", "それでも",
        "本当に", "非常に", "絶対に", "一緒に", "別に", "先に", "急に", "確かに", "次に", "常に", "互いに", "主に", "共に",
        "一般に", "実に", "次第に", "滅多に", "ほかに", "他に", "すぐに", "いつも", "何でも",
        "こんなに", "そんなに", "あんなに", "どんなに", "ちゃんと", "後で", "あとで", "または", "又は", "実は",
        "でも", "なんで", "だけでなく", "仕方がない", "しょうがない",
    ]
    static let TE_ENDING = "て"
    static let HELPERS_AFTER_TE: Set<String> = ["い", "いる"]
    static let START_OF_IDIOMS_WITH_PARTICLES = "気"
    static let SMALL_TSU: Set<Character> = ["っ", "ッ"]
    static let LONG_VOWEL_MARK: Character = "ー"
}
