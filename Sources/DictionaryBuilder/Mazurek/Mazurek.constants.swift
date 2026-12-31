import Foundation
import WordModel

extension Mazurek {
    static let POLISH_GLOSS = "pol"
    static let CHARACTERS_AROUND_GLOSS = CharacterSet(charactersIn: " ,")
    static let USUALLY_KANA = "word usually written using kana alone"
    static let SEARCH_ONLY: Set = ["search-only kanji form", "search-only kana form"]
    static let MAIN_MARKS: Set = ["ichi1", "news1", "spec1", "gai1"]
    static let FREQUENCY_MARK = "nf"
    static let UNKNOWN_FREQUENCY = 99
    static let UNKNOWN_PRIORITY = 999
    static let FIRST_PRIORITY_OUTSIDE_LESSONS = 100
    static let COUNTERS_GROUP = "COUNTERS"
    static let MAX_LABELS = 2
    static let LABEL_SEPARATOR = ", "

    static let UNSURE_MARK = "???"
    static let MISSING_GLOSS = TextPattern(#"^\?{2,}$"#)
    static let LOANWORD_ORIGIN = TextPattern(
        #"(?:^|[,;] )(?:ang|and|fra|niem|chin|łać|łac|wło|por|kor|ros|hol|hisz|his|szwe)\.?: .*$"#)
    static let NUMBER = TextPattern("[0-9０-９〇一二三四五六七八九十]+")
    static let NOT_NUMBER_WORDS: Set = ["十分", "一日", "二三日"]

    enum LABEL {
        static let SUFFIX = "przyrostek"
        static let PREFIX = "przedrostek"
        static let COUNTER = "klasyfikator"
        static let AUXILIARY = "wyraz posiłkowy"
        static let AUXILIARY_VERB = "czasownik posiłkowy"
        static let SURU_VERB = "czasownik z する"
    }

    static let PARTICLE = "particle"
    static let COUNTER = "counter"
    static let AFFIXES: Set = [LABEL.SUFFIX, LABEL.PREFIX, LABEL.COUNTER]
    static let AUXILIARIES: Set = [LABEL.AUXILIARY, LABEL.AUXILIARY_VERB]

    static let LABELS = [
        "noun (common) (futsuumeishi)": PART_OF_SPEECH.NOUN,
        "noun or participle which takes the aux. verb suru": LABEL.SURU_VERB,
        "nouns which may take the genitive case particle 'no'": "przymiotnik na の",
        "adjectival nouns or quasi-adjectives (keiyodoshi)": "przymiotnik na な",
        "adjective (keiyoushi)": PART_OF_SPEECH.I_ADJECTIVE,
        "adjective (keiyoushi) - yoi/ii class": PART_OF_SPEECH.I_ADJECTIVE,
        "auxiliary adjective": "przymiotnik posiłkowy",
        "'taru' adjective": "przymiotnik na たる",
        "'ku' adjective (archaic)": "przymiotnik dawny",
        "'shiku' adjective (archaic)": "przymiotnik dawny",
        "archaic/formal form of na-adjective": "przymiotnik dawny",
        "pre-noun adjectival (rentaishi)": PART_OF_SPEECH.PRENOMINAL,
        "noun or verb acting prenominally": PART_OF_SPEECH.PRENOMINAL,
        "adverb (fukushi)": PART_OF_SPEECH.ADVERB,
        "adverb taking the 'to' particle": "przysłówek z と",
        "adverbial noun (fukushitekimeishi)": PART_OF_SPEECH.NOUN,
        "noun (temporal) (jisoumeishi)": PART_OF_SPEECH.NOUN,
        "noun, used as a suffix": LABEL.SUFFIX,
        "noun, used as a prefix": LABEL.PREFIX,
        "proper noun": PART_OF_SPEECH.NAME,
        "expressions (phrases, clauses, etc.)": "wyrażenie",
        "interjection (kandoushi)": PART_OF_SPEECH.INTERJECTION,
        "suffix": LABEL.SUFFIX,
        "prefix": LABEL.PREFIX,
        "pronoun": PART_OF_SPEECH.PRONOUN,
        PARTICLE: PART_OF_SPEECH.PARTICLE,
        "conjunction": PART_OF_SPEECH.CONJUNCTION,
        COUNTER: LABEL.COUNTER,
        "numeric": PART_OF_SPEECH.NUMERAL,
        "auxiliary": LABEL.AUXILIARY,
        "auxiliary verb": LABEL.AUXILIARY_VERB,
        "copula": "łącznik",
        "suru verb - included": LABEL.SURU_VERB,
    ]

    static let TEXTBOOK_READINGS = [
        "三才": "さんさい",
        "眼": "め",
        "御飯": "ごはん",
        "御酒": "おさけ",
        "御手洗": "おてあらい",
        "貴女": "あなた",
        "一寸": "ちょっと",
        "捷い": "はやい",
        "傍": "そば",
        "遇う": "あう",
        "空ける": "あける",
        "空く": "あく",
        "脚": "あし",
        "良人": "おっと",
        "処": "ところ",
        "応え": "こたえ",
        "咽喉": "のど",
        "華": "はな",
        "歳": "とし",
        "街": "まち",
        "路": "みち",
        "圧す": "おす",
        "毀れる": "こわれる",
        "決る": "きまる",
        "終": "おわり",
        "謀る": "はかる",
    ]
}
