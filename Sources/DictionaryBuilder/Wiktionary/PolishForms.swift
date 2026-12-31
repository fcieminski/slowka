import WordModel

enum PolishForms {
    static func complete(_ words: inout WordList) {
        var groups: [String: [WordKey]] = [:]
        for key in words.keys where !key.headword.contains(" ") {
            if LABELS_WITH_LISTED_FORMS.contains(key.label) { words[key].forms += listedForms(of: key.headword) }
            if let declension = declension(of: key) { groups[declension, default: []].append(key) }
        }
        for group in groups.values { addFormsByAnalogy(to: group, in: &words) }
    }

    private static func listedForms(of headword: String) -> [String] {
        if let comparative = COMPARATIVES[headword] { return [comparative, SUPERLATIVE_PREFIX + comparative] }
        return LISTED[headword]?.split(separator: " ").map(String.init) ?? []
    }

    private static func declension(of key: WordKey) -> String? {
        let isLikeAdjective =
            LABELS_LIKE_ADJECTIVE.contains(key.label) && DECLINED_LIKE_ADJECTIVE.matches(key.headword)
        return isLikeAdjective ? PART_OF_SPEECH.ADJECTIVE : DECLENSIONS[key.label]
    }

    private static func addFormsByAnalogy(to group: [WordKey], in words: inout WordList) {
        let analogy = Analogy(
            models: group.filter { !words[$0].forms.isEmpty }.map { key in
                let word = words[key]
                return Analogy.Model(
                    headword: key.headword, inflection: word.inflection, forms: word.forms + word.derivedForms)
            })
        for key in group where words[key].forms.isEmpty {
            words[key].derivedForms = analogy.forms(of: key.headword, inflection: words[key].inflection)
        }
    }
}
