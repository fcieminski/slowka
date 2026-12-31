import DictionaryBuilder
import Foundation

nonisolated enum DICTIONARY_ADDRESSES {
    private static let WIKTIONARY = URL(string: "https://kaikki.org/plwiktionary")!
    private static let UNIMORPH = URL(string: "https://raw.githubusercontent.com/unimorph")!
    private static let WIKDICT = URL(string: "https://download.wikdict.com/dictionaries/sqlite/2")!

    static let WHOLE_WIKTIONARY = WIKTIONARY.appending(path: "raw-wiktextract-data.jsonl.gz")

    static func wiktionary(_ nameOfLanguage: String) -> URL {
        WIKTIONARY.appending(path: nameOfLanguage)
            .appending(path: "kaikki.org-dictionary-\(nameOfLanguage.filter(\.isLetter)).jsonl.gz")
    }

    static func uniMorph(_ language: String) -> URL? {
        UniMorph.FILES[language].map { UNIMORPH.appending(path: "\($0)/master/\($0)") }
    }

    static func wikDict(_ language: String) -> URL? {
        WikDict.LANGUAGES.contains(language) ? WIKDICT.appending(path: "\(language)-pl.sqlite3") : nil
    }
}

nonisolated extension DictionarySite {
    static let NOT_SAVED: Set<URLError.Code> = [.cannotCreateFile, .cannotWriteToFile]

    enum STATUS {
        static let SUCCESS = 200
        static let NOT_FOUND = 404
        static let GONE = 410
    }
}
