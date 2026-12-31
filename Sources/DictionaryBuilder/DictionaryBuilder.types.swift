import Foundation
import WordModel

public enum DictionaryError: LocalizedError, Equatable {
    case unreachable
    case damaged
    case missing
    case notSaved

    public var errorDescription: String? {
        switch self {
        case .unreachable: TEXTS.UNREACHABLE
        case .damaged: TEXTS.DAMAGED
        case .missing: TEXTS.MISSING
        case .notSaved: TEXTS.NOT_SAVED
        }
    }
}

public struct DictionaryLanguage: Hashable, Sendable {
    public let code: String
    public let nameInWiktionary: String
    public let wordCount: Int
}

public struct DictionarySources: Sendable {
    public let wiktionary: URL
    public let uniMorph: URL?
    public let wikDict: URL?

    public init(wiktionary: URL, uniMorph: URL? = nil, wikDict: URL? = nil) {
        self.wiktionary = wiktionary
        self.uniMorph = uniMorph
        self.wikDict = wikDict
    }
}

struct BuiltDictionary: Sendable {
    let language: DictionaryLanguage
    let popularities: [WordKey: Int]
}
