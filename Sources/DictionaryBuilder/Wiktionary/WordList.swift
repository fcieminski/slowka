struct WordList: Sendable {
    private(set) var keys: [WordKey] = []
    private var words: [WordKey: WiktionaryWord] = [:]

    subscript(key: WordKey) -> WiktionaryWord {
        get { words[key] ?? WiktionaryWord() }
        set {
            if words.updateValue(newValue, forKey: key) == nil { keys.append(key) }
        }
    }

    mutating func merge(_ word: WiktionaryWord, into key: WordKey) {
        if words[key]?.append(word) == nil { self[key] = word }
    }
}
