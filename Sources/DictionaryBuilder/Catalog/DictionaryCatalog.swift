import Foundation
import WordModel

public struct DictionaryCatalog: Sendable {
    public static let FILE_NAME = "dictionary-catalog.sqlite"

    public let languages: [DictionaryLanguage]
    private let database: Database

    public init(_ file: URL) throws {
        database = try Database(path: file.path, readOnly: true)
        languages = try database.query(CATALOG_QUERIES.LANGUAGES) {
            DictionaryLanguage(code: $0.text(0), nameInWiktionary: $0.text(1), wordCount: Int($0.integer(2)))
        }
    }

    public func language(_ code: String) -> DictionaryLanguage? { languages.first { $0.code == code } }

    func popularities(of language: String) throws -> [WordKey: Int] {
        let rows = try database.query(CATALOG_QUERIES.POPULARITIES, [.text(language)]) {
            (WordKey(headword: $0.text(0), label: $0.text(1)), Int($0.integer(2)))
        }
        return Dictionary(uniqueKeysWithValues: rows)
    }

    func redirects() throws -> [Redirect] {
        try database.query(CATALOG_QUERIES.REDIRECTS) { Redirect(title: $0.text(0), target: $0.text(1)) }
    }

    static func write(_ dictionaries: [BuiltDictionary], redirects: [Redirect], to file: URL) throws {
        let database = try Database(path: file.path)
        try database.transaction {
            try database.execute(CATALOG_QUERIES.SCHEMA)
            for dictionary in dictionaries {
                let language = dictionary.language
                try database.run(
                    CATALOG_QUERIES.INSERT_LANGUAGE,
                    [.text(language.code), .text(language.nameInWiktionary), .integer(Int64(language.wordCount))])
                for (key, count) in dictionary.popularities {
                    try database.run(
                        CATALOG_QUERIES.INSERT_POPULARITY,
                        [.text(language.code), .text(key.headword), .text(key.label), .integer(Int64(count))])
                }
            }
            for redirect in redirects {
                try database.run(CATALOG_QUERIES.INSERT_REDIRECT, [.text(redirect.title), .text(redirect.target)])
            }
        }
        try database.execute(CATALOG_QUERIES.FINISH)
    }
}
