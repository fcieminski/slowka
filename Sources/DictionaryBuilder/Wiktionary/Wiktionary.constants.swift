import Foundation
import WordModel

extension Wiktionary {
    static let LANGUAGE_CODE_LENGTH = 2
    static let CODES_WITHOUT_LANGUAGE: Set = ["gr"]
}

enum TAGS {
    static let PARTICIPLE = "participle"
    static let DESCRIPTIVE: Set = ["transliteration", "transcription"]
    static let UNLIKELY_FORMS: [Set<String>] = [
        ["potential", "rare", "first-person"], ["potential", "rare", "second-person"],
    ]
    static let FORMS: Set = [
        "form-of", PARTICIPLE, "imperative", "nominative", "genitive", "dative", "accusative", "instrumental", "locative",
        "vocative",
    ]
    static let INFLECTION = ["masculine", "feminine", "neuter", "perfective", "imperfective"]
}

enum LABELS {
    static let PROVERB = "przysłowie"
    static let OF_TITLE = [
        "rzeczownikowa": PART_OF_SPEECH.NOUN,
        "rzeczownik odczasownikowy": PART_OF_SPEECH.NOUN,
        "przymiotnikowa": PART_OF_SPEECH.ADJECTIVE,
        "przymiotnikowym": PART_OF_SPEECH.ADJECTIVE,
        "przysłówkowa": PART_OF_SPEECH.ADVERB,
        "przyimkowa": PART_OF_SPEECH.PREPOSITION,
        "partykułowa": PART_OF_SPEECH.PARTICLE,
        "wykrzyknikowa": PART_OF_SPEECH.INTERJECTION,
        "wykrzyknika": PART_OF_SPEECH.INTERJECTION,
        "czasownika": PART_OF_SPEECH.VERB,
        "liczebnik główny": PART_OF_SPEECH.NUMERAL,
        "liczebnik porządkowy": PART_OF_SPEECH.NUMERAL,
        "liczebnikowa": PART_OF_SPEECH.NUMERAL,
        "zaimek osobowy": PART_OF_SPEECH.PRONOUN,
        "zaimek pytajny": PART_OF_SPEECH.PRONOUN,
        "zaimkowy": PART_OF_SPEECH.PRONOUN,
        "zaimka": PART_OF_SPEECH.PRONOUN,
        "pytajny": PART_OF_SPEECH.PRONOUN,
        "związek frazeologiczny": "fraza",
        "związek wyrazów": "fraza",
        "zwrot": "fraza",
        "wyrażenie": "fraza",
        "słowotwórczy": "cząstka słowa",
        "przyrostkowy": "przyrostek",
        "przedrostkowy": "przedrostek",
        "sentencja łacińska": "sentencja",
        "sentencja starogrecka": "sentencja",
    ]
    static let OF_ORIGIN = [
        ("diminutive", "zdrobnienie"),
        ("augmentative", "zgrubienie"),
        ("adjective", PART_OF_SPEECH.ADJECTIVE),
        ("adverb", PART_OF_SPEECH.ADVERB),
        ("variant", "wariant"),
    ].map { (tag: $0.0, label: $0.1) }
}

enum PATTERNS {
    private static let LINK_WORDS = "(?:od|czasownika|przymiotnika|przysłówka|rzeczownika|zaimka|liczebnika|imiesłowu)"
    static let REFERENCES = [
        TextPattern(#"^zobacz ekwiwalent w piśmie uproszczonym:\s*(?<target>\S+)"#),
        TextPattern(#"^zob\. (?<target>[^()→]+)\((?<meaning>.+)\)$"#),
        TextPattern(
            #"^(?<description>.*?)(?:(?<!\w)\#(LINK_WORDS)(?!\w)|zob\.|→):?\s*"#
                + #"(?:(?:\#(LINK_WORDS)(?!\w)|zob\.|→):?\s*)*(?:to\s+)?(?<target>[^→;]+)(?:→\s*(?<meaning>.*))?"#),
    ]
    static let TARGET_SEPARATOR = TextPattern(",| lub | oraz | / ")
    static let VARIANT = TextPattern(#"^(?:zob\.|→|aspekt )"#)
    static let COMPARISON = TextPattern(#"stopień (?:naj)?wyższy od:? (?<target>\w+)"#)
    static let ORIGIN = TextPattern(#"^\W*od\b"#)
    static let PARENTHESES = TextPattern(#"\([^)]*\)"#)
    static let PARENTHESES_OR_ACCENT = TextPattern(#"\([^)]*\)|\u0301"#)
    static let FORM_SEPARATOR = TextPattern(#"\n| / | lub "#)
    static let FORM_NOTE = TextPattern(#"\([^)]*\)|\w+\.(?=\s)"#)
    static let JAPANESE_READING = TextPattern(
        #"^(?:\S+ ?\()?(?<reading>[ぁ-ゖァ-ヺー.・]+)(?:, [a-z ]+)?\)? ?[→-] ?(?<sense>.+)$"#)
}

extension Reference {
    static let CHARACTERS_AROUND_TARGET = CharacterSet(charactersIn: " .:!?")
    static let GRAMMAR_WORDS: Set = [
        "lp", "lm", "lmn", "mn", "ż", "m", "n", "r", "c", "b", "d", "ms", "w", "i", "a", "o", "l", "oraz", "lub", "do", "z",
        "ter", "os", "osoba", "osoby", "pierwsza", "druga", "trzecia", "pierwszej", "drugiej", "trzeciej", "ii", "iii",
        "poj", "mnogiej", "mnoga", "pojedynczej", "pojedyncza", "liczba", "liczby", "liczbie", "sg", "pl", "sing", "czas",
        "czasu", "czasy", "cz", "przesz", "przysz", "przeszły", "przeszłego", "teraźniejszy", "teraźniejszego", "przyszły",
        "przyszłego", "prosty", "prostego", "złożonego", "literacki", "literackiego", "dokonany", "dokonanego",
        "niedokonany", "niedokonanego", "zaprzeszłego", "tryb", "trybu", "oznajmujący", "oznajmującego", "rozkazujący",
        "rozkazującego", "rozk", "łączący", "łączącego", "łącznego", "przypuszczającego", "warunkowy", "warunkowego",
        "subjonctif", "indicatif", "conditionnel", "simple", "présent", "imparfait", "imiesłów", "imiesłowu", "imiesł",
        "ims", "bierny", "biernego", "czynny", "czynnego", "przymiotnikowy", "przymiotnikowego", "przysłówkowy",
        "współczesny", "uprzedni", "zaprzeczony", "bezokolicznik", "bezokolicznika", "strona", "strony", "czynna", "czynnej",
        "bierna", "biernej", "medialno", "forma", "formy", "form", "skrócona", "ściągnięta", "dawna", "krótka", "odmieniona",
        "określona", "nieokreślona", "określonej", "osobowa", "bezosobowa", "deklinacyjna", "fleksyjna", "apokopatyczna",
        "żeńska", "męska", "nijaka", "dzierżawcza", "dzierżawczej", "nieregularna", "słaba", "mocna", "rodzaj", "rodzaju",
        "rodz", "nijaki", "nijakiego", "żeński", "żeńskiego", "męski", "męskiego", "męskoosobowy", "niemęskoosobowy", "mos",
        "nmos", "męskoosobowa", "stopień", "stopnia", "st", "wyższy", "wyższego", "najwyższy", "najwyższego", "gradus",
        "comparativus", "superlativus", "rzecz", "odczas", "odprzym", "char", "gw", "aspekt", "infinitivus", "praesentis",
        "praes", "perfecti", "supinum", "participium", "passivi", "activi", "activum", "passivum", "gerundium",
        "indicativus", "act", "per", "ind", "nom", "acc", "voc", "abl", "gen", "dat", "ablativus", "akk", "nominativ",
    ]
}

extension InflectedForms {
    static let REFLEXIVE_PRONOUN = "się"
    static let ADJECTIVE_ENDINGS = ["y", "ego", "emu", "ym", "ej", "ą", "e", "ych", "ymi"]
}

extension WiktionaryImport {
    static let RANK_WEIGHTS: [String: [FormKind: Double]] = [
        LANGUAGE_CODES.POLISH: [.headword: 1280, .form: 40, .derivedForm: 10],
        LANGUAGE_CODES.ENGLISH: [.headword: 40, .form: 30, .derivedForm: 10],
    ]
    static let OTHER_RANK_WEIGHTS: [FormKind: Double] = [.headword: 40, .form: 10, .derivedForm: 10]
    static let RANK_AFTER_HEADWORDS = 1_000_000
    static let ORDER_AFTER_MAZUREK = [2]
    static let REFLEXIVE_ENDING = " się"
    static let ABBREVIATION_END: Character = "."
    static let SYLLABLE_SEPARATORS: Set<Character> = [".", "・"]
    static let PRONOUN_PLACEHOLDERS = [
        "one's": ["my", "your", "his", "her", "its", "our", "their"],
        "oneself": [
            "myself", "yourself", "himself", "herself", "itself", "ourselves", "yourselves", "themselves",
        ],
    ]
}
