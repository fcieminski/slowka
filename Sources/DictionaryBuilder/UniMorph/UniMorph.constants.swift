import WordModel

extension UniMorph {
    public static let FILES = ["es": "spa", "it": "ita", "nl": "nld", "sv": "swe", "tr": "tur", "uk": "ukr"]
    static let COLUMN_COUNT = 3
    static let NOUN = "N"
    static let LABELS = [
        NOUN: PART_OF_SPEECH.NOUN, "V": PART_OF_SPEECH.VERB, "ADJ": PART_OF_SPEECH.ADJECTIVE, "PROPN": PART_OF_SPEECH.NAME,
    ]
    static let LABELS_COMPLETED_BY_ANALOGY = [PART_OF_SPEECH.NOUN, PART_OF_SPEECH.ADJECTIVE]
    static let SINGULAR = "SG"
    static let GENDERS: Set = ["MASC", "FEM"]
    static let NOUN_WITH_GENDER_FEATURE_COUNT = 3
}
