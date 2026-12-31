import WordModel

extension WikDict {
    public static let LANGUAGES: Set = ["es", "it", "nl", "sv", "tr"]
    static let PART_SEPARATOR = "__"
    static let WORD_SEPARATOR: Character = "_"
    static let TRANSLATION_SEPARATOR = " | "
    static let LABELS = [
        "ad": PART_OF_SPEECH.NOUN,
        "adjc": PART_OF_SPEECH.ADJECTIVE,
        "adjektiv": PART_OF_SPEECH.ADJECTIVE,
        "adjetivo": PART_OF_SPEECH.ADJECTIVE,
        "advb": PART_OF_SPEECH.ADVERB,
        "adverb": PART_OF_SPEECH.ADVERB,
        "adverbio": PART_OF_SPEECH.ADVERB,
        "agg": PART_OF_SPEECH.ADJECTIVE,
        "avv": PART_OF_SPEECH.ADVERB,
        "belirteç": PART_OF_SPEECH.ADVERB,
        "eylem": PART_OF_SPEECH.VERB,
        "name": PART_OF_SPEECH.NAME,
        "nome": PART_OF_SPEECH.NAME,
        "noun": PART_OF_SPEECH.NOUN,
        "sost": PART_OF_SPEECH.NOUN,
        "substantiv": PART_OF_SPEECH.NOUN,
        "sustantivo": PART_OF_SPEECH.NOUN,
        "sustantivo_propio": PART_OF_SPEECH.NAME,
        "verb": PART_OF_SPEECH.VERB,
        "verbo": PART_OF_SPEECH.VERB,
        "özel_ad": PART_OF_SPEECH.NAME,
        "ön_ad": PART_OF_SPEECH.ADJECTIVE,
    ]
}
