extension EnglishSentence {
    struct Rule {
        let isMet: KeyPath<EnglishSentence, Bool> & Sendable
        let partsOfSpeech: [String]
    }
}
