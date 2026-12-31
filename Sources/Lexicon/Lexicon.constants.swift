import WordModel

extension String {
    static let IGNORED_SCALARS: Set<Unicode.Scalar> = ["\u{AD}", "\u{301}", "\u{307}"]
    static let APOSTROPHES: Set<Unicode.Scalar> = ["\u{2018}", "\u{2019}", "\u{2BB}", "\u{2BC}"]
}

extension Lexicon {
    public static let FILE_TYPE = "sqlite"
    public static let SCHEMA_VERSION: Int64 = 3

    enum LIMITS {
        static let MAX_PHRASE_WORDS = 5
        static let MAX_FORMS_OF_PHRASE_WORD = 3
    }
    enum RANK_WEIGHTS {
        static let HEADWORD: Int64 = 4
        static let INFLECTED_FORM: Int64 = 3
    }
    static let LANGUAGES_WITH_RULES = SystemTagger.LANGUAGES.union([LANGUAGE_CODES.POLISH])
    static let LANGUAGES_WITH_DOTLESS_I: Set = ["tr", "az"]
    static let DOTLESS_I = "ı"
    static let ENGLISH_POSSESSIVE = "'s"
    static let POLISH_REFLEXIVE = "się"
}

extension LexiconMatch {
    static let FIRST_IMPORTED_RANK: Int64 = 900_000
}

extension Capital {
    static let SENTENCE_ENDS = ".!?…:"
}

extension SystemTagger {
    static let LANGUAGES: Set<String> = [LANGUAGE_CODES.ENGLISH, "de", "fr", "es", "pt", "ru"]
}

extension EnglishEndings {
    enum LIMITS {
        static let MIN_NOUN_LENGTH = 2
        static let MIN_BASE_LENGTH = 3
    }
    static let PLURAL = "s"
    static let LONG_PLURAL = "es"
    static let LETTERS_BEFORE_LONG_PLURAL = ["s", "x", "z", "ch", "sh", "o"]
    static let DOUBLING_LAST_CONSONANT: Set = ["ed", "ing", "er", "est"]
    nonisolated(unsafe) static let SHORT_STEM_WITH_SINGLE_CONSONANT = /[^aeiou]*[aeiou][^aeiouwxy]/

    static let ALL = [
        Ending(text: "ies", replacements: ["y", "ie"], partsOfSpeech: [PART_OF_SPEECH.NOUN, PART_OF_SPEECH.VERB]),
        Ending(text: "ves", replacements: ["f", "fe"], partsOfSpeech: [PART_OF_SPEECH.NOUN]),
        Ending(
            text: PLURAL, replacements: [""],
            partsOfSpeech: [PART_OF_SPEECH.NOUN, PART_OF_SPEECH.VERB, PART_OF_SPEECH.NAME, PART_OF_SPEECH.ACRONYM]),
        Ending(text: LONG_PLURAL, replacements: [""], partsOfSpeech: [PART_OF_SPEECH.NOUN, PART_OF_SPEECH.VERB]),
        Ending(text: "men", replacements: ["man"], partsOfSpeech: [PART_OF_SPEECH.NOUN]),
        Ending(text: "ied", replacements: ["y", "ie"], partsOfSpeech: [PART_OF_SPEECH.VERB]),
        Ending(text: "ed", replacements: ["e", ""], partsOfSpeech: [PART_OF_SPEECH.VERB]),
        Ending(text: "ying", replacements: ["ie"], partsOfSpeech: [PART_OF_SPEECH.VERB]),
        Ending(text: "ing", replacements: ["e", ""], partsOfSpeech: [PART_OF_SPEECH.VERB]),
        Ending(text: "ier", replacements: ["y"], partsOfSpeech: [PART_OF_SPEECH.ADJECTIVE]),
        Ending(text: "er", replacements: ["e", ""], partsOfSpeech: [PART_OF_SPEECH.ADJECTIVE]),
        Ending(text: "iest", replacements: ["y"], partsOfSpeech: [PART_OF_SPEECH.ADJECTIVE]),
        Ending(text: "est", replacements: ["e", ""], partsOfSpeech: [PART_OF_SPEECH.ADJECTIVE]),
    ]
}
