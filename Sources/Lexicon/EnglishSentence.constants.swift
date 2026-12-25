import NaturalLanguage

extension EnglishSentence {
    enum ENDINGS {
        static let GERUND = "ing"
        static let PLURAL = "s"
    }

    enum WORDS {
        static let LET = "let"
        static let POSSESSIVE_OR_LETS_ENDINGS: Set = ["'s", "’s"]
        static let LIKE = "like"
        static let IT = "it"
        static let AND = "and"
        static let SIZE = "size"
        static let LAST = "last"
        static let LEFT = "left"
        static let RIGHT = "right"

        static let INDEFINITE_ARTICLES: Set = ["a", "an"]
        static let BEFORE_NOUN = INDEFINITE_ARTICLES.union(["the", "my", "your", "his", "her", "its", "our", "their"])
        static let BEFORE_OBJECT = BEFORE_NOUN.union(["this", "these", "those", "some", "all"])
        static let BEFORE_SINGULAR = INDEFINITE_ARTICLES.union(["this", "that", "another", "each", "every"])
        static let BEFORE_COMMAND: Set = ["please", "then"]
        static let BEFORE_NOUN_LEFT = BEFORE_NOUN.union(["from", "to"])
        static let BETWEEN_SIDES: Set = ["and", "or", "to", "then"]
        static let BETWEEN_SUBJECT_AND_VERB: Set = ["all", "both"]
        static let BEFORE_ARTICLES = BETWEEN_SUBJECT_AND_VERB.union(["half"])
        static let STARTING_EXAMPLE: Set = ["this", "that", "these", "those", "her"]
        static let STARTING_CLAUSE: Set = ["but", "because", "when", "if"]

        static let OBJECT_PRONOUNS: Set = ["me", "him", "us", "them"]
        static let COMMAND_PRONOUNS = OBJECT_PRONOUNS.union([IT, "yourself", "yourselves"])
        static let PLURAL_PRONOUNS: Set = ["i", "you", "we", "they"]
        static let HELPING_VERBS: Set = [
            "do", "does", "did", "will", "would", "can", "ca", "could", "must", "should", "may", "might",
        ]
        static let NEGATIONS: Set = ["not", "n't", "n’t"]
        static let TURNING: Set = ["turn", "go", "look", "keep", "move", "bear", "walk", "drive"]
        static let ADJECTIVES_OR_VERBS: Set = ["open", "close", "fit", LAST]
        static let MISTAKEN_TAGS_OF_STARTING_PREPOSITIONS: [String: NLTag] = [LIKE: .interjection, "round": .adverb]

        static let TIMES_AND_MEASURES: Set = [
            "minute", "hour", "day", "night", "morning", "afternoon", "evening", "week", "weekend", "month", "year", "time",
            "way", SIZE, "season", "spring", "summer", "autumn", "winter", "christmas", "easter",
            "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday",
        ]
        static let PLURALS_USED_AS_ADJECTIVES = TIMES_AND_MEASURES.union([
            "sport", "sale", "saving", "good", "custom", "arm", "math", "physic",
        ])
    }

    static let QUESTION_MARK = "?"
    static let VERB_FRAME = "They will "
    static let BEFORE_NOUN_TAGS: Set<NLTag> = [.determiner, .adjective, .number]
    static let NOUN_PHRASE_TAGS = BEFORE_NOUN_TAGS.union([.noun])
    static let TAGS_MISTAKEN_FOR_VERB: Set<NLTag> = [.noun, .adjective, .adverb]
    static let OUTSIDE = Token(text: "", tag: .sentenceTerminator, range: "".startIndex..<"".endIndex, lemma: "")
}
