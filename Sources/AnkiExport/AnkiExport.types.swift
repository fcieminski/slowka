import Foundation
import WordModel

public struct AnkiOptions: Codable, Equatable, Sendable {
    public var furigana = true
    public var audio = true
    public var sentence = true
    public var reverseCard = false
    public var changedAt = Date.distantPast

    public init() {}

    public init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        furigana = try saved.decodeIfPresent(Bool.self, forKey: .furigana) ?? furigana
        audio = try saved.decodeIfPresent(Bool.self, forKey: .audio) ?? audio
        sentence = try saved.decodeIfPresent(Bool.self, forKey: .sentence) ?? sentence
        reverseCard = try saved.decodeIfPresent(Bool.self, forKey: .reverseCard) ?? reverseCard
        changedAt = try saved.decodeIfPresent(Date.self, forKey: .changedAt) ?? changedAt
    }
}

public struct AnkiNote: Sendable {
    public let word: Word
    public let languageName: String
    public let ruby: [RubySegment]
    public let places: [Range<String.Index>]
    public let audio: URL?

    public init(word: Word, languageName: String, ruby: [RubySegment], places: [Range<String.Index>], audio: URL?) {
        self.word = word
        self.languageName = languageName
        self.ruby = ruby
        self.places = places
        self.audio = audio
    }
}

public struct AnkiExportError: LocalizedError {
    let details: String
    public var errorDescription: String? { "Nie udało się spakować kart Anki: \(details)" }
}

enum AnkiField: String, CaseIterable {
    case word = "Słowo"
    case furigana = "Furigana"
    case meaning = "Znaczenie"
    case meaningRemark = "Uwaga"
    case sentence = "Zdanie"
    case sentenceWithGap = "Zdanie z luką"
    case audio = "Wymowa"
    case language = "Język"
    case reverseCard = "Karta odwrotna"
}
