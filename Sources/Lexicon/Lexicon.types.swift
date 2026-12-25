import Foundation
import NaturalLanguage
import WordModel

public struct DictionarySource: Hashable, Sendable {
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
        Plik słownika jest uszkodzony albo pochodzi z innej wersji aplikacji. \
        Usuń plik \(path) i uruchom ./build.sh, żeby zbudować słownik od nowa.
        """
    }
}

struct LexiconMatch {
    let entry: LexiconEntry
    let isInflected: Bool
    let rank: Int64
}

extension SystemTagger {
    struct Tags {
        let lemma: String?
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

extension EnglishSentence {
    struct Token {
        let text: String
        let tag: NLTag
        let range: Range<String.Index>
        let lemma: String

        var isBaseForm: Bool { lemma == text }
        var isWord: Bool { text.contains { $0.isLetter || $0.isNumber } }
        var isPlural: Bool { tag == .noun && !isBaseForm && !text.hasSuffix(ENDINGS.GERUND) }
    }
}
