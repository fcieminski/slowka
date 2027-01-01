import WordStore

extension AddReply {
    init(_ result: AddResult) {
        switch result {
        case .added(let word): self.init(word: word, isNew: true, gainedSentence: false)
        case .existing(let word, let gainedSentence): self.init(word: word, isNew: false, gainedSentence: gainedSentence)
        }
    }
}
