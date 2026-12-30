import WordModel

extension EnglishSentence {
    static let RULES = [
        Rule(isMet: \.isDirection, partsOfSpeech: PARTS.ADVERB),
        Rule(isMet: \.isStartOfClause, partsOfSpeech: PARTS.CONJUNCTION),
        Rule(isMet: \.isStartingAdverb, partsOfSpeech: PARTS.ADVERB),
        Rule(isMet: \.isPronoun, partsOfSpeech: PARTS.PRONOUN),
        Rule(isMet: \.isDeterminer, partsOfSpeech: PARTS.DETERMINER),
        Rule(isMet: \.isLastOrNextTime, partsOfSpeech: PARTS.ADJECTIVE),
        Rule(isMet: \.isAdverbAfterObject, partsOfSpeech: PARTS.ADVERB),
        Rule(isMet: \.isLiking, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isClosing, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isLeaving, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isSubjectBeforeBe, partsOfSpeech: PARTS.NOUN),
        Rule(isMet: \.isDegree, partsOfSpeech: PARTS.ADVERB),
        Rule(isMet: \.isAdverbAfterLinkingVerb, partsOfSpeech: PARTS.ADVERB),
        Rule(isMet: \.isVerbAfterLinkingVerb, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isPrepositionAfterLinkingVerb, partsOfSpeech: PARTS.PREPOSITION),
        Rule(isMet: \.isAfterLinkingVerb, partsOfSpeech: PARTS.ADJECTIVE),
        Rule(isMet: \.isLastAfterDeterminer, partsOfSpeech: PARTS.NOUN),
        Rule(isMet: \.isAfterDeterminer, partsOfSpeech: PARTS.ADJECTIVE),
        Rule(isMet: \.isShortAdverb, partsOfSpeech: PARTS.ADVERB),
        Rule(isMet: \.isVerbAfterHave, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isLastAfterHave, partsOfSpeech: PARTS.NOUN),
        Rule(isMet: \.isAfterHave, partsOfSpeech: PARTS.ADJECTIVE),
        Rule(isMet: \.isAdverbAfterVerb, partsOfSpeech: PARTS.ADVERB),
        Rule(isMet: \.isAfterSubject, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isPreposition, partsOfSpeech: PARTS.PREPOSITION),
        Rule(isMet: \.isLastAfterTransitiveVerb, partsOfSpeech: PARTS.NOUN),
        Rule(isMet: \.isAfterTransitiveVerb, partsOfSpeech: PARTS.ADJECTIVE),
        Rule(isMet: \.isAdverbWithEnding, partsOfSpeech: PARTS.ADVERB),
        Rule(isMet: \.isLastAfterAdjective, partsOfSpeech: PARTS.NOUN),
        Rule(isMet: \.isLastAfterHelpingVerb, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isAfterPlural, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isCommand, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isBeforeObject, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isGerundAfterPreposition, partsOfSpeech: PARTS.VERB),
        Rule(isMet: \.isLastAfterPreposition, partsOfSpeech: PARTS.NOUN),
        Rule(isMet: \.isAfterPreposition, partsOfSpeech: PARTS.ADJECTIVE),
    ]

    enum PARTS {
        static let NOUN = [PART_OF_SPEECH.NOUN, PART_OF_SPEECH.NAME, PART_OF_SPEECH.PRONOUN, PART_OF_SPEECH.ADJECTIVE]
        static let VERB = [PART_OF_SPEECH.VERB, PART_OF_SPEECH.PHRASAL_VERB, PART_OF_SPEECH.ADVERB]
        static let ADJECTIVE = [
            PART_OF_SPEECH.ADJECTIVE, PART_OF_SPEECH.NUMERAL, PART_OF_SPEECH.DETERMINER, PART_OF_SPEECH.NOUN, PART_OF_SPEECH.VERB,
        ]
        static let ADVERB = [PART_OF_SPEECH.ADVERB, PART_OF_SPEECH.ADJECTIVE]
        static let PREPOSITION = [PART_OF_SPEECH.PREPOSITION, PART_OF_SPEECH.CONJUNCTION, PART_OF_SPEECH.DETERMINER]
        static let DETERMINER = [PART_OF_SPEECH.DETERMINER, PART_OF_SPEECH.NUMERAL, PART_OF_SPEECH.PRONOUN]
        static let PRONOUN = [PART_OF_SPEECH.PRONOUN, PART_OF_SPEECH.NUMERAL, PART_OF_SPEECH.DETERMINER]
        static let CONJUNCTION = [PART_OF_SPEECH.CONJUNCTION, PART_OF_SPEECH.ADVERB]
    }

    enum MARKS {
        static let COMMA = ","
        static let SENTENCE_ENDS: Set = [".", "!", "?", ";", ":", "—", "…"]
        static let ALL = SENTENCE_ENDS.union([COMMA])
    }

    enum ENDINGS {
        static let ADVERB = "ly"
        static let GERUND = "ing"
        static let PAST = "ed"
        static let IRREGULAR_PAST = "en"
        static let PLURAL = "s"
        static let NOT_PLURAL = ["ss", "'s"]
    }

    enum LIMITS {
        static let MIN_PLURAL_LENGTH = 4
        static let MIN_LENGTH_BEFORE_ENDING = 2
        static let MAX_WORDS_IN_SUBJECT = 4
        static let MIN_COMMAND_LENGTH = 3
        static let MIN_IRREGULAR_PAST_LENGTH = 5
        static let MAX_DISTANCE_IN_QUESTION = 3
    }

    enum WORDS {
        static let DETERMINERS: Set = [
            "a", "an", "the", "my", "your", "his", "her", "its", "our", "their", "this", "that", "these", "those", "some", "any",
            "no", "every", "each", "many", "few", "much", "more", "most", "several", "another", "other", "one", "two", "three",
            "four", "five", "ten", "first", "last", "whose", "which", "what",
        ]
        static let QUANTIFIERS: Set = ["all", "both", "either", "neither", "none", "mine"]
        static let LAST_AND_NEXT: Set = ["last", "next"]
        static let LIKE = "like"
        static let CLOSE = "close"
        static let LEFT = "left"
        static let TO = "to"
        static let ORDER: Set = ["first", "last"]
        static let AMOUNTS: Set = ["much", "more", "most"]
        static let SUBJECTS: Set = [
            "i", "you", "he", "she", "it", "we", "they", "who", "people", "everyone", "nobody", "somebody", "someone",
            "children", "kids", "parents", "friends", "students", "men", "women", "boys", "girls", "guests", "neighbours",
        ]
        static let OBJECTS: Set = [
            "me", "you", "him", "her", "it", "us", "them", "this", "that", "these", "those", "myself", "yourself", "himself",
            "herself", "itself", "ourselves", "themselves", "everyone", "everything", "something", "anything",
        ]
        static let HELPING_VERBS: Set = [
            "do", "does", "did", "can", "could", "will", "would", "shall", "should", "may", "might", "must", "don't", "doesn't",
            "didn't", "won't", "can't", "cannot", "couldn't", "wouldn't", "shouldn't",
        ]
        static let BEFORE_VERBS = HELPING_VERBS.union([
            "to", "i'll", "you'll", "he'll", "she'll", "it'll",
            "we'll", "they'll", "i'd", "you'd", "he'd", "she'd", "we'd", "they'd", "let's", "please", "never", "always", "often",
            "usually", "sometimes",
        ])
        static let STARTING_QUESTION: Set = ["am", "is", "are", "was", "were", "isn't", "aren't", "wasn't", "weren't"]
        static let BE = STARTING_QUESTION.union([
            "be", "been", "being", "i'm", "you're", "he's", "she's", "it's", "we're", "they're", "that's",
        ])
        static let BY = "by"
        static let TRANSITIVE_VERBS: Set = [
            "need", "needs", "needed", "want", "wants", "wanted", "likes", "loves", "loved", "hates", "make", "makes", "made",
            "take",
            "takes", "took", "give", "gives", "gave", "drinks", "drank", "eat", "eats", "ate", "buy", "buys", "bought", "sell",
            "sells", "sold", "bring", "brings", "brought", "wear", "wears", "wore", "offers", "offered", "contains", "contained",
            "causes", "caused", "plays", "uses", "speaks", "spoke", "serves", "served", "cooks", "enjoys", "enjoyed", "prefers",
        ]
        static let VERBS_AFTER_NOUN: Set = [
            "went", "came", "took", "made", "said", "gave", "broke", "fell", "saw", "found", "told", "began", "ran", "stood",
            "sat",
            "lost", "won", "rose", "grew", "flew", "drove", "kept", "hurts", "goes", "comes", "takes", "gives", "makes", "wants",
            "says", "starts",
        ]
        static let QUESTIONS: Set = ["what", "where", "when", "why", "how", "who"]
        static let KEEP: Set = ["keep", "keeps", "kept"]
        static let LINKING_VERBS = BE.union(KEEP).union([
            "feel", "feels", "felt", "feeling", "seem", "seems", "seemed", "look", "looks", "looked", "sound", "sounds",
            "sounded",
            "smell", "smells", "taste", "tastes", "become", "becomes", "became", "get", "gets", "got", "getting", "stay", "stays",
            "stayed",
        ])
        static let DEGREES: Set = ["very", "so", "too", "quite", "really", "rather", "pretty", "as", "more", "less"]
        static let ADVERBS_BEFORE_VERBS: Set = [
            "never", "always", "often", "usually", "sometimes", "not", "also", "just", "still", "even", "only", "already", "ever",
        ]
        static let ADJECTIVES_LIKE_VERBS: Set = [
            "amazing", "annoying", "boring", "charming", "confusing", "depressing", "disappointing", "embarrassing", "exciting",
            "frightening", "interesting", "relaxing", "shocking", "surprising", "tiring", "willing", "worrying",
        ]
        static let HAVE: Set = [
            "have", "has", "had", "having", "i've", "you've", "we've", "they've", "haven't", "hasn't", "hadn't",
        ]
        static let PREPOSITIONS: Set = [
            "in", "on", "at", "of", "for", "from", "with", "by", "about", "into", "over", "under", "after", "before", "through",
            "during", "without", "between", "against", "near", "behind", "around", "across", "along", "past", "up", "down",
            "off", "since", "until", "like", "inside", "outside", "round", "above", "below", "beside", "opposite", "except",
            "onto", "towards", "upon", "beyond", "as",
        ]
        static let CONJUNCTIONS: Set = [
            "and", "or", "but", "because", "if", "when", "while", "that", "then", "so", "although", "though", "where", "as",
            "than", "not",
        ]
        static let STARTING_CLAUSE: Set = [
            "while", "once", "if", "when", "because", "although", "though", "since", "unless", "until", "whereas",
        ]
        static let BEFORE_CLAUSE = STARTING_CLAUSE.union(["that", "before", "after", "so", "as", "than"])
        static let SHORT_ADVERBS: Set = [
            "even", "just", "still", "only", "almost", "already", "yet", "soon", "then", "now", "here", "there",
        ]
        static let PARTICLES: Set = ["up", "down", "off", "out", "back", "away", "over"]
        static let PLACES: Set = ["back", "home", "inside", "outside", "upstairs", "downstairs", "abroad", "away"]
        static let ADVERBS_LIKE_ADJECTIVES = PLACES.union([
            "fast", "hard", "late", "early", "long", "close", "high", "low", "tight", "wide", "deep", "well", "better", "best",
            "far",
            "straight", "loud", "past",
        ])
        static let VERBS_LIKE_ADVERBS: Set = ["back", "close"]
        static let NOT_ADVERBS_WITH_ENDING: Set = [
            "fly", "supply", "multiply", "reply", "apply", "rely", "family", "bully", "belly", "jelly", "ally", "rally",
            "assembly",
            "butterfly", "lily", "july", "italy",
        ]
        static let MOVING: Set = [
            "turn", "turns", "turned", "turning", "go", "goes", "went", "going", "keep", "look", "looked", "come", "came",
            "comes", "walk", "walked", "drive", "drove", "run", "ran", "step", "move", "moved", "get", "gets", "got", "getting",
        ]
        static let TIMES: Set = [
            "minute", "hour", "day", "night", "morning", "afternoon", "evening", "week", "weekend", "month", "year", "time",
            "spring",
            "summer", "autumn", "winter", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday",
            "christmas",
        ]
        static let BEFORE_TIMES: Set = ["every", "each", "this", "that", "all", "last", "next"]
        static let TIME_ADVERBS: Set = ["ago", "later", "today", "tomorrow", "yesterday", "tonight"]
        static let DIRECTIONS: Set = ["left", "right", "back", "home", "straight", "fast"]
    }

    static let AFTER_PHRASE = MARKS.ALL.union(WORDS.PREPOSITIONS).union(WORDS.CONJUNCTIONS).union(WORDS.LINKING_VERBS)
        .union(WORDS.DEGREES).union(WORDS.TIME_ADVERBS)
        .union(WORDS.HAVE).union(WORDS.BEFORE_VERBS)
    static let OUTSIDE = "."
    static let APOSTROPHE = "'"
    static let CURLY_APOSTROPHE = "’"
    nonisolated(unsafe) static let WORD_OR_MARK = /[\p{L}\p{N}]+(?:['’-][\p{L}\p{N}]+)*|[.,!?;:—…]/
}
