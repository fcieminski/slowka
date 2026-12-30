import NaturalLanguage

extension EnglishSentence {
    struct Token {
        let text: String
        let tag: NLTag
        let range: Range<String.Index>
        let lemma: String

        var isBaseForm: Bool { lemma == text }
        var isWord: Bool { text.contains { $0.isLetter || $0.isNumber } }
        var isPlural: Bool { tag == .noun && !isBaseForm && !text.hasSuffix(ENDINGS.GERUND) }
    }
}
