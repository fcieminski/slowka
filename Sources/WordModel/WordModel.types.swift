import Foundation

public enum MeaningSource: String, Codable, Sendable {
    case none, dictionary, machineTranslation, user
}

public enum SpokenForm: String, Codable, Sendable {
    case written, reading
}

public struct Word: Identifiable, Hashable, Codable, Sendable {
    public var id: UUID
    public var language: String
    public var headword: String
    public var reading: String
    public var surface: String
    public var partOfSpeech: String
    public var meaning: String
    public var meaningSource: MeaningSource
    public var sentence: String
    public var origin: String
    public var needsReview: Bool
    public var isLearned: Bool
    public var spokenForm: SpokenForm
    public var createdAt: Date
    public var modifiedAt: Date

    public init(
        id: UUID = UUID(), language: String, headword: String, reading: String = "", surface: String = "",
        partOfSpeech: String = "", meaning: String = "", meaningSource: MeaningSource = .none, sentence: String = "",
        origin: String = "", needsReview: Bool = false, isLearned: Bool = false, spokenForm: SpokenForm = .written,
        createdAt: Date = Date(), modifiedAt: Date = Date()
    ) {
        self.id = id
        self.language = language
        self.headword = headword
        self.reading = reading
        self.surface = surface.isEmpty ? headword : surface
        self.partOfSpeech = partOfSpeech
        self.meaning = meaning
        self.meaningSource = meaningSource
        self.sentence = sentence
        self.origin = origin
        self.needsReview = needsReview
        self.isLearned = isLearned
        self.spokenForm = spokenForm
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
    }

    public func isSameEntry(as other: Word) -> Bool {
        language == other.language && headword == other.headword && reading == other.reading
    }

    public var spokenText: String { spokenForm == .reading && !reading.isEmpty ? reading : headword }
}

public struct LexiconEntry: Identifiable, Hashable, Sendable {
    public let id: Int64
    public let language: String
    public let headword: String
    public let reading: String
    public let partOfSpeech: String
    public let senses: [String]

    public init(
        id: Int64, language: String, headword: String, reading: String, partOfSpeech: String, senses: [String]
    ) {
        self.id = id
        self.language = language
        self.headword = headword
        self.reading = reading
        self.partOfSpeech = partOfSpeech
        self.senses = senses
    }
}

public struct RubySegment: Hashable, Codable, Sendable {
    public let base: String
    public let ruby: String

    public init(base: String, ruby: String) {
        self.base = base
        self.ruby = ruby
    }
}

public struct SentencePiece: Hashable, Codable, Sendable {
    public let segments: [RubySegment]
    public let isWord: Bool

    public init(segments: [RubySegment], isWord: Bool) {
        self.segments = segments
        self.isWord = isWord
    }
}

public struct LanguageGuess: Equatable, Sendable {
    public let code: String
    public let isCertain: Bool

    public init(code: String, isCertain: Bool) {
        self.code = code
        self.isCertain = isCertain
    }
}
