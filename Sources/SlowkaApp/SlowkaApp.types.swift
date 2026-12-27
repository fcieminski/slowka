import WordModel

enum WordTab: Hashable {
    case language(String)
    case review
    case learned
}

enum Notice {
    case added(Word)
    case known(Word, gainedSentence: Bool)
    case failure(String)
}

extension AnkiExporter {
    public struct Outcome {
        public let count: Int
        public let withoutVoice: [Word]
        public let unreadable: [Word]
    }
}
