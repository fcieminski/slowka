import WordModel

enum SystemTagger {
    static func tags(of word: String, at place: Range<String.Index>?, in sentence: String, language: String) -> Tags {
        guard language == LANGUAGE_CODES.ENGLISH else { return Tags(lemmas: [], partsOfSpeech: []) }
        let lemmas = EnglishEndings.bases(of: LexiconDatabase.fold(word), endings: ENDINGS).map(\.base)
            .filter { $0.count >= EnglishEndings.LIMITS.MIN_BASE_LENGTH }
        let found = place.flatMap { EnglishSentence(sentence, wordAt: $0) }
        return Tags(lemmas: lemmas, partsOfSpeech: found?.partsOfSpeech ?? [])
    }
}
