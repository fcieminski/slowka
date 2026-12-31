import Foundation
import WordModel

public struct DictionarySource: Hashable, Codable, Sendable {
    public let name: String
    public let license: String
    public let licenseURL: String
    public let url: String
    public let downloadedOn: String
}

public struct LexiconHeadword: Sendable {
    public let id: Int64
    public let headword: String
    public let partsOfSpeech: [String]
    public let priority: Int
}

public struct LexiconFileError: LocalizedError, Equatable {
    public let path: String

    public var errorDescription: String? {
        """
        Słownik jest uszkodzony albo pochodzi z innej wersji aplikacji. \
        Usuń \(path) i uruchom ./build.sh, żeby zbudować słowniki od nowa.
        """
    }
}

struct LexiconMatch {
    let entry: LexiconEntry
    let isInflected: Bool
    let rank: Int64

    var isImported: Bool { rank >= Self.FIRST_IMPORTED_RANK }
}

extension SystemTagger {
    struct Tags {
        let lemmas: [String]
        let partsOfSpeech: [String]
    }
}

extension EnglishEndings {
    struct Ending {
        let text: String
        let replacements: [String]
        let partsOfSpeech: Set<String>
    }
}
