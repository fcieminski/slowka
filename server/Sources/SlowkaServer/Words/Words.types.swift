import Foundation
import Hummingbird
import WordModel

struct WordCard: ResponseEncodable {
    let word: Word
    let ruby: [RubySegment]
    let sentence: [SentencePiece]
    let otherEntries: [Word]
}

struct TextPiece: Encodable {
    let text: String
    let isWord: Bool
    let start: Int
    let length: Int
}

struct TextChoice: Encodable {
    let text: String
    let pieces: [TextPiece]
}

struct LookupReply: ResponseEncodable {
    var card: WordCard?
    var choice: TextChoice?
}

struct AddReply: ResponseEncodable {
    let word: Word
    let isNew: Bool
    let gainedSentence: Bool
}

struct SavedWord: Encodable {
    let card: WordCard
    let isNew: Bool
    let gainedSentence: Bool
}

struct CaptureReply: ResponseEncodable {
    var saved: SavedWord?
    var choice: TextChoice?
}

struct TextRequest: Decodable {
    let text: String
}

struct SelectionRequest: Decodable {
    let text: String
    let context: String
    let offset: Int
    let origin: String
}

struct PlaceRequest: Decodable {
    let text: String
    let start: Int
    let length: Int
    var origin: String?
}

struct LearnedRequest: Decodable {
    let isLearned: Bool
}

struct WordChanges: Decodable {
    let language: String?
    let headword: String?
    let reading: String?
    let surface: String?
    let partOfSpeech: String?
    let meaning: String?
    let meaningSource: MeaningSource?
    let sentence: String?
    let spokenForm: SpokenForm?
}

struct WordsFileColumn: Sendable {
    let title: String
    let value: @Sendable (Word) -> String
}
