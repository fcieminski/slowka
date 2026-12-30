struct EnglishSentence {
    private let words: [String]
    private let index: Int

    init?(_ sentence: String, wordAt place: Range<String.Index>) {
        let found = sentence.matches(of: Self.WORD_OR_MARK)
        guard let index = found.firstIndex(where: { $0.range.overlaps(place) }) else { return nil }
        words = found.map { $0.output.lowercased().replacing(Self.CURLY_APOSTROPHE, with: Self.APOSTROPHE) }
        self.index = index
    }

    var partsOfSpeech: [String] { Self.RULES.first { self[keyPath: $0.isMet] }?.partsOfSpeech ?? [] }

    private func word(_ index: Int) -> String { words.indices.contains(index) ? words[index] : Self.OUTSIDE }
    private var word: String { words[index] }
    private var previous: String { word(index - 1) }
    private var beforePrevious: String { word(index - 2) }
    private var next: String { word(index + 1) }
    private var afterNext: String { word(index + 2) }

    private var governorIndex: Int { words[..<index].lastIndex { !isAdverb($0) } ?? -1 }
    private var governor: String { word(governorIndex) }
    private func isAdverb(_ word: String) -> Bool {
        WORDS.DEGREES.contains(word) || WORDS.ADVERBS_BEFORE_VERBS.contains(word) || hasAdverbEnding(word)
    }
    private func hasAdverbEnding(_ word: String) -> Bool {
        word.hasSuffix(ENDINGS.ADVERB) && !WORDS.NOT_ADVERBS_WITH_ENDING.contains(word)
    }

    private var isFirst: Bool { MARKS.ALL.contains(previous) }
    private var isLastInPhrase: Bool { Self.AFTER_PHRASE.contains(next) || isBeforeTime }
    private var isBeforeTime: Bool { WORDS.BEFORE_TIMES.contains(next) && WORDS.TIMES.contains(afterNext) }
    private var isBeforeSubject: Bool {
        let subject = next.prefix { String($0) != Self.APOSTROPHE }
        return WORDS.SUBJECTS.contains(String(subject)) && !MARKS.ALL.contains(afterNext)
    }
    var isBeforeObject: Bool {
        (WORDS.DETERMINERS.contains(next) || WORDS.OBJECTS.contains(next) || WORDS.QUANTIFIERS.contains(next)) && !isBeforeTime
    }

    private var isPast: Bool {
        hasEnding(ENDINGS.PAST, word)
            || word.hasSuffix(ENDINGS.IRREGULAR_PAST) && word.count >= LIMITS.MIN_IRREGULAR_PAST_LENGTH
    }
    private var isGerund: Bool { hasEnding(ENDINGS.GERUND, word) }
    private func hasEnding(_ ending: String, _ word: String) -> Bool {
        word.hasSuffix(ending) && word.count >= ending.count + LIMITS.MIN_LENGTH_BEFORE_ENDING
    }

    private var clause: [String] { Array(words[..<index].reversed().prefix { !MARKS.ALL.contains($0) }) }
    private var isAfterHelpingVerb: Bool { clause.contains(where: WORDS.HELPING_VERBS.contains) }
    var isAfterPlural: Bool {
        governor.count >= LIMITS.MIN_PLURAL_LENGTH && governor.hasSuffix(ENDINGS.PLURAL)
            && !ENDINGS.NOT_PLURAL.contains(where: governor.hasSuffix) && !WORDS.SUBJECTS.contains(word(governorIndex - 1))
            && !WORDS.TRANSITIVE_VERBS.contains(governor) && clause.count <= LIMITS.MAX_WORDS_IN_SUBJECT
    }
}

extension EnglishSentence {
    var isDirection: Bool { WORDS.MOVING.contains(previous) && WORDS.DIRECTIONS.contains(word) }
    var isStartOfClause: Bool {
        WORDS.BEFORE_CLAUSE.contains(word) && isBeforeSubject
            || isFirst && WORDS.STARTING_CLAUSE.contains(word) && (!isLastInPhrase || isBeforeObject)
    }
    var isPronoun: Bool { isLikeDeterminer && !WORDS.AMOUNTS.contains(word) && isLastInPhrase && !isAfterDeterminer }
    var isStartingAdverb: Bool {
        isFirst && (WORDS.SHORT_ADVERBS.contains(word) || next == MARKS.COMMA && !WORDS.QUANTIFIERS.contains(word))
    }
    var isDeterminer: Bool { isLikeDeterminer && !isLastInPhrase }
    private var isLikeDeterminer: Bool {
        (WORDS.DETERMINERS.contains(word) || WORDS.QUANTIFIERS.contains(word)) && !WORDS.ORDER.contains(word)
    }

    var isLastOrNextTime: Bool { WORDS.LAST_AND_NEXT.contains(word) && WORDS.TIMES.contains(next) }
    var isAdverbAfterObject: Bool {
        WORDS.OBJECTS.contains(previous) && WORDS.PARTICLES.contains(word) && !isBeforeObject
    }
    var isLiking: Bool { word == WORDS.LIKE && isInQuestionWithNoun }
    var isClosing: Bool {
        word == WORDS.CLOSE && next != WORDS.TO
            && (WORDS.SUBJECTS.contains(previous) || isAfterPlural || isAfterHelpingVerb && !WORDS.DEGREES.contains(previous))
    }
    var isLeaving: Bool { word == WORDS.LEFT && isLastInPhrase && !isAfterDeterminer && !isAfterPreposition }
    private var isInQuestionWithNoun: Bool {
        isInQuestion(startingWith: WORDS.HELPING_VERBS) && !WORDS.LINKING_VERBS.contains(previous)
            && !clause.contains(where: WORDS.SUBJECTS.contains)
    }
    var isSubjectBeforeBe: Bool { isFirst && WORDS.BE.contains(next) }

    var isDegree: Bool { WORDS.DEGREES.contains(word) && !isLastInPhrase && !isBeforeObject && !isAfterDeterminer }

    var isAdverbAfterLinkingVerb: Bool {
        isAfterLinkingVerb && (WORDS.SHORT_ADVERBS.contains(word) || WORDS.PLACES.contains(word))
    }
    var isVerbAfterLinkingVerb: Bool { isAfterLinkingVerb && (isPast && next == WORDS.BY || isProgressive) }
    private var isProgressive: Bool {
        isGerund && (isAfterBe || WORDS.KEEP.contains(governor)) && !WORDS.ADJECTIVES_LIKE_VERBS.contains(word)
    }
    var isPrepositionAfterLinkingVerb: Bool {
        isAfterLinkingVerb && (word == WORDS.LIKE || isPreposition && !WORDS.SHORT_ADVERBS.contains(next))
    }
    var isAfterLinkingVerb: Bool { WORDS.LINKING_VERBS.contains(governor) || isAfterBe }
    private var isAfterBe: Bool { WORDS.BE.contains(governor) || isInQuestionWithBe }
    private var isInQuestionWithBe: Bool {
        isInQuestion(startingWith: WORDS.STARTING_QUESTION)
            && !isAfterDeterminer && !isAfterPreposition && !WORDS.BEFORE_VERBS.contains(previous)
    }
    private func isInQuestion(startingWith verbs: Set<String>) -> Bool {
        let start = clause.reversed().drop(while: WORDS.QUESTIONS.contains)
        return start.first.map(verbs.contains) == true && start.count <= LIMITS.MAX_DISTANCE_IN_QUESTION
    }

    var isLastAfterDeterminer: Bool {
        isAfterDeterminer && (isLastInPhrase || hasEnding(ENDINGS.PAST, next) || WORDS.VERBS_AFTER_NOUN.contains(next))
    }
    var isAfterDeterminer: Bool { WORDS.DETERMINERS.contains(previous) }
    var isShortAdverb: Bool { WORDS.SHORT_ADVERBS.contains(word) }

    var isVerbAfterHave: Bool {
        isAfterHave
            && (isGerund || hasEnding(ENDINGS.PAST, word) || isBeforeObject || WORDS.ADVERBS_BEFORE_VERBS.contains(previous))
    }
    var isLastAfterHave: Bool { isAfterHave && isLastInPhrase }
    var isAfterHave: Bool { WORDS.HAVE.contains(governor) }

    var isAdverbAfterVerb: Bool {
        WORDS.ADVERBS_LIKE_ADJECTIVES.contains(word) && isLastInPhrase && !isAfterPreposition && !isFirst
            && !(WORDS.VERBS_LIKE_ADVERBS.contains(word) && WORDS.BEFORE_VERBS.contains(previous))
    }
    var isAfterSubject: Bool {
        WORDS.BEFORE_VERBS.contains(previous) || WORDS.BEFORE_VERBS.contains(governor) || WORDS.SUBJECTS.contains(governor)
    }
    var isPreposition: Bool { WORDS.PREPOSITIONS.contains(word) && !isLastInPhrase && !isAfterPreposition }

    var isLastAfterTransitiveVerb: Bool { isAfterTransitiveVerb && isLastInPhrase }
    var isAfterTransitiveVerb: Bool {
        WORDS.TRANSITIVE_VERBS.contains(governor) && !WORDS.DETERMINERS.contains(word(governorIndex - 1)) && !isGerund
    }

    var isAdverbWithEnding: Bool { hasAdverbEnding(word) && !isBeforeObject }

    var isLastAfterAdjective: Bool {
        WORDS.DETERMINERS.contains(beforePrevious) && isLastInPhrase && !isAfterPlural
            && !WORDS.HELPING_VERBS.contains(word(index - 3))
    }
    var isLastAfterHelpingVerb: Bool { isAfterHelpingVerb && isLastInPhrase && !isAfterPreposition }
    var isCommand: Bool {
        isFirst && word.count >= LIMITS.MIN_COMMAND_LENGTH && WORDS.PREPOSITIONS.contains(next)
    }

    var isGerundAfterPreposition: Bool { isGerund && isAfterPreposition }
    var isLastAfterPreposition: Bool { isAfterPreposition && isLastInPhrase }
    var isAfterPreposition: Bool { WORDS.PREPOSITIONS.contains(previous) }
}
