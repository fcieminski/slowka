import NaturalLanguage
import WordModel

extension LexiconDatabase {
    static let SCHEMA_VERSION: Int64 = 2
    static let IGNORED_SCALARS: Set<Unicode.Scalar> = ["\u{AD}", "\u{301}"]
}

extension Lexicon {
    enum LIMITS {
        static let MAX_PHRASE_WORDS = 5
        static let MAX_FORMS_OF_PHRASE_WORD = 3
    }
    enum RANK_WEIGHTS {
        static let HEADWORD: Int64 = 4
        static let INFLECTED_FORM: Int64 = 3
    }
    static let LANGUAGES_WITH_RULES = SystemTagger.LANGUAGES.union([LANGUAGE_CODES.POLISH])
    static let ENGLISH_POSSESSIVE = "'s"
    static let POLISH_REFLEXIVE = "się"
}

extension Capital {
    static let SENTENCE_ENDS = ".!?…:"
}

extension SystemTagger {
    static let LANGUAGES: Set<String> = [LANGUAGE_CODES.ENGLISH, "de", "fr", "es", "pt", "ru"]

    static let PARTS_OF_SPEECH: [NLTag: [String]] = [
        .noun: [
            PART_OF_SPEECH.NOUN, PART_OF_SPEECH.NAME, PART_OF_SPEECH.ACRONYM, PART_OF_SPEECH.ABBREVIATION,
            PART_OF_SPEECH.PRONOUN,
        ],
        .verb: [PART_OF_SPEECH.VERB, PART_OF_SPEECH.PHRASAL_VERB, PART_OF_SPEECH.PARTICIPLE],
        .adjective: [PART_OF_SPEECH.ADJECTIVE, PART_OF_SPEECH.NUMERAL, PART_OF_SPEECH.DETERMINER],
        .adverb: [PART_OF_SPEECH.ADVERB, PART_OF_SPEECH.ADJECTIVE, PART_OF_SPEECH.CONJUNCTION],
        .number: [PART_OF_SPEECH.NUMERAL, PART_OF_SPEECH.PRONOUN],
        .pronoun: [PART_OF_SPEECH.PRONOUN, PART_OF_SPEECH.CONJUNCTION],
        .interjection: [PART_OF_SPEECH.INTERJECTION, PART_OF_SPEECH.PARTICLE],
        .preposition: [PART_OF_SPEECH.PREPOSITION, PART_OF_SPEECH.ADVERB, PART_OF_SPEECH.CONJUNCTION],
        .determiner: [PART_OF_SPEECH.DETERMINER] + PART_OF_SPEECH.ARTICLES + [PART_OF_SPEECH.PRONOUN, PART_OF_SPEECH.ADJECTIVE],
        .particle: [PART_OF_SPEECH.PARTICLE, PART_OF_SPEECH.ADVERB, PART_OF_SPEECH.PREPOSITION, PART_OF_SPEECH.ADJECTIVE],
        .conjunction: [PART_OF_SPEECH.CONJUNCTION, PART_OF_SPEECH.PREPOSITION, PART_OF_SPEECH.PRONOUN],
    ]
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
