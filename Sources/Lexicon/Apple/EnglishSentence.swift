import NaturalLanguage

struct EnglishSentence {
    private let sentence: String
    private let tokens: [Token]
    private let index: Int

    static func correctedTag(_ tag: NLTag, at place: Range<String.Index>, in sentence: String) -> NLTag {
        let tokens = tokens(of: sentence)
        guard let index = tokens.firstIndex(where: { $0.range == place }) else { return tag }
        let context = EnglishSentence(sentence: sentence, tokens: tokens, index: index)
        let rules: [KeyPath<EnglishSentence, NLTag?>] = [
            \.leftOrRight,
            \.startingPreposition,
            \.wordBeforeArticle,
            \.verbBeforeObject,
            \.verbWithoutObject,
            \.verbAfterHelpingVerb,
            \.verbAfterPlural,
            \.nounAfterArticle,
        ]
        for rule in rules {
            if let corrected = context[keyPath: rule] { return corrected }
        }
        return tag
    }

    private static func tokens(of text: String) -> [Token] {
        let tagger = SystemTagger.tagger(for: text, language: .english)
        var tokens: [Token] = []
        tagger.enumerateTags(in: text.startIndex..<text.endIndex, unit: .word, scheme: .lexicalClass, options: .omitWhitespace) {
            tag, range in
            let lemma = tagger.tag(at: range.lowerBound, unit: .word, scheme: .lemma).0?.rawValue
            let word = text[range].lowercased()
            let singular = text[range].hasSuffix(ENDINGS.PLURAL) ? String(word.dropLast()) : word
            tokens.append(Token(text: word, tag: tag ?? .otherWord, range: range, lemma: lemma?.lowercased() ?? singular))
            return true
        }
        return tokens
    }

    private func token(_ index: Int) -> Token { tokens.indices.contains(index) ? tokens[index] : Self.OUTSIDE }
    private var word: Token { tokens[index] }
    private var previous: Token { token(index - 1) }
    private var beforePrevious: Token { token(index - 2) }
    private var next: Token { token(index + 1) }
    private var after: ArraySlice<Token> { tokens[(index + 1)...] }
    private var isFirst: Bool { !previous.isWord }
    private var isCommand: Bool { isFirst || WORDS.BEFORE_COMMAND.contains(previous.text) }
    private var isQuestion: Bool { tokens.contains { $0.text == Self.QUESTION_MARK } }

    private var leftOrRight: NLTag? {
        guard [WORDS.LEFT, WORDS.RIGHT].contains(word.text), !Self.NOUN_PHRASE_TAGS.contains(next.tag) else { return nil }
        if WORDS.TURNING.contains(previous.lemma), !Self.BEFORE_NOUN_TAGS.contains(beforePrevious.tag) { return .adverb }
        let isAfterLeft = WORDS.BETWEEN_SIDES.contains(previous.text) && tokens[..<index].contains { $0.text == WORDS.LEFT }
        if word.text == WORDS.RIGHT { return isAfterLeft ? .adverb : nil }
        let isAfterAdjective = previous.tag == .adjective && word.tag == .adjective
        return WORDS.BEFORE_NOUN_LEFT.contains(previous.text) || isAfterAdjective ? .noun : nil
    }

    private var startingPreposition: NLTag? {
        isFirst && next.isWord && WORDS.MISTAKEN_TAGS_OF_STARTING_PREPOSITIONS[word.text] == word.tag ? .preposition : nil
    }

    private var wordBeforeArticle: NLTag? {
        guard WORDS.BEFORE_ARTICLES.contains(word.text), !nounsAfterDeterminer.isEmpty else { return nil }
        return word.tag == .conjunction && after.contains { $0.text == WORDS.AND } ? nil : .determiner
    }

    private var verbBeforeObject: NLTag? {
        guard Self.TAGS_MISTAKEN_FOR_VERB.contains(word.tag) || word.tag == .interjection else { return nil }
        if WORDS.OBJECT_PRONOUNS.contains(next.text), word.tag == .noun || word.tag == .adjective { return .verb }
        guard isCommand, word.isBaseForm, isVerbInFrame(word) else { return nil }
        let object = WORDS.COMMAND_PRONOUNS.contains(next.text) ? after.prefix(1) : nounsAfterDeterminer
        guard let noun = object.first else { return nil }
        let isRightAfterArticle =
            WORDS.BEFORE_NOUN.contains(next.text) && object.startIndex == index + 2 && noun.lemma != WORDS.SIZE
        guard isRightAfterArticle || !WORDS.TIMES_AND_MEASURES.contains(noun.lemma) else { return nil }
        return token(object.endIndex).tag == .verb ? nil : .verb
    }

    private var verbWithoutObject: NLTag? {
        let isTurn = isCommand && WORDS.TURNING.contains(word.text) && [WORDS.LEFT, WORDS.RIGHT].contains(next.text)
        let isProposal = beforePrevious.text == WORDS.LET && WORDS.POSSESSIVE_OR_LETS_ENDINGS.contains(previous.text)
        return isTurn || (isProposal && isVerbInFrame(word)) ? .verb : nil
    }

    private var verbAfterHelpingVerb: NLTag? {
        guard word.tag != .verb, !isLastTime, let helper = clause[..<index].firstIndex(where: { $0.tag == .verb }),
            WORDS.HELPING_VERBS.contains(tokens[helper].text),
            !clause[(helper + 1)...].prefix(while: \.isWord).contains(where: { $0.tag == .verb })
        else { return nil }
        let between = tokens[(helper + 1)..<index]
        let subject = between.filter { $0.tag != .adverb }
        guard let last = subject.last else {
            return between.contains { WORDS.NEGATIONS.contains($0.text) } && isVerbInFrame(word) ? .verb : nil
        }
        guard isQuestion, isOneNoun(subject), !WORDS.BEFORE_NOUN.contains(last.text) else { return nil }
        let goesOn =
            word.text != WORDS.LIKE && after.drop { $0.tag == .adverb && !isVerbInFrame($0) }.first.map(isVerbInFrame) == true
        return !goesOn && isVerbInFrame(word) ? .verb : nil
    }

    private var isLastTime: Bool { word.text == WORDS.LAST && WORDS.TIMES_AND_MEASURES.contains(next.text) }

    private var verbAfterPlural: NLTag? {
        guard !isQuestion, after.contains(where: { $0.tag == .sentenceTerminator }), !clause.contains(where: { $0.tag == .verb })
        else { return nil }
        let subject = subject
        let parts = subject.split { $0.text == WORDS.AND }
        guard let first = subject.first, let noun = subject.last, parts.allSatisfy(isOneNoun) else { return nil }
        let isPlural =
            noun.isPlural && !WORDS.BEFORE_SINGULAR.contains(first.text) && !WORDS.PLURALS_USED_AS_ADJECTIVES.contains(noun.lemma)
        guard word.text == WORDS.LIKE else {
            let canBeVerb = !isDescription && !isLastTime && Self.TAGS_MISTAKEN_FOR_VERB.contains(word.tag)
            return isPlural && canBeVerb && isVerbInFrame(word) ? .verb : nil
        }
        if WORDS.PLURAL_PRONOUNS.contains(noun.text) { return .verb }
        guard isPlural || parts.count > 1, !hasVerbAfterExample else { return nil }
        return WORDS.BEFORE_NOUN.contains(first.text) || isBeforeOneThing ? .verb : nil
    }

    private var subject: ArraySlice<Token> {
        clause[..<index].reversed()
            .prefix { $0.isWord && !WORDS.POSSESSIVE_OR_LETS_ENDINGS.contains($0.text) }
            .reversed()
            .filter { $0.tag != .adverb && !WORDS.BETWEEN_SUBJECT_AND_VERB.contains($0.text) }
            .drop { $0.text == WORDS.AND }
    }

    private var isDescription: Bool {
        word.tag == .adjective && (next.tag == .sentenceTerminator || !WORDS.ADJECTIVES_OR_VERBS.contains(word.text))
    }

    private var hasVerbAfterExample: Bool { nouns(in: clause[(index + 1)...]).dropFirst().contains(where: isVerbInFrame) }

    private var isBeforeOneThing: Bool {
        if next.text == WORDS.IT { return true }
        let rest = clause[(index + 1)...]
        let nouns = nouns(in: rest)
        guard !WORDS.STARTING_EXAMPLE.contains(next.text), !nouns.isEmpty else { return false }
        let following = rest[nouns.endIndex...].first(where: \.isWord) ?? Self.OUTSIDE
        return [.sentenceTerminator, .preposition].contains(following.tag)
    }

    private var nounAfterArticle: NLTag? {
        word.tag == .adjective && WORDS.INDEFINITE_ARTICLES.contains(previous.text)
            && [.sentenceTerminator, .preposition].contains(next.tag) ? .noun : nil
    }

    private var clause: ArraySlice<Token> {
        tokens.split { $0.tag == .sentenceTerminator || WORDS.STARTING_CLAUSE.contains($0.text) }.first {
            $0.indices.contains(index)
        } ?? tokens[index...index]
    }

    private var nounsAfterDeterminer: ArraySlice<Token> {
        WORDS.BEFORE_OBJECT.contains(next.text) ? nouns(in: after.dropFirst()) : []
    }

    private func nouns(in words: ArraySlice<Token>) -> ArraySlice<Token> {
        words.drop { Self.BEFORE_NOUN_TAGS.contains($0.tag) }.prefix { $0.tag == .noun }
    }

    private func isOneNoun(_ phrase: some Collection<Token>) -> Bool {
        if phrase.count == 1, phrase.first?.tag == .pronoun { return true }
        return phrase.allSatisfy { Self.NOUN_PHRASE_TAGS.contains($0.tag) } && phrase.count { $0.tag == .noun } <= 1
    }

    private func isVerbInFrame(_ word: Token) -> Bool {
        let text = Self.VERB_FRAME + word.text + sentence[word.range.upperBound...]
        let place = text.index(text.startIndex, offsetBy: Self.VERB_FRAME.count)
        return SystemTagger.tagger(for: text, language: .english).tag(at: place, unit: .word, scheme: .lexicalClass).0 == .verb
    }
}
