extension Mazurek {
    struct Writing: Sendable {
        let text: String
        let notes: Set<String>
        let marks: Set<String>
    }

    struct Reading: Sendable {
        let text: String
        let notes: Set<String>
        let marks: Set<String>
        let onlyFor: [String]
        let isWithoutKanji: Bool

        func fits(_ writing: String) -> Bool {
            notes.isDisjoint(with: SEARCH_ONLY) && !isWithoutKanji && (onlyFor.isEmpty || onlyFor.contains(writing))
        }
    }

    struct Sense: Sendable {
        let gloss: String
        let partsOfSpeech: [String]
        let notes: [String]
    }
}
