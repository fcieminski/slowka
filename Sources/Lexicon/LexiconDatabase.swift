import Foundation
import WordModel

struct LexiconDatabase: Sendable {
    let language: String
    private let database: Database
    let sources: [DictionarySource]

    init(file: URL) throws {
        language = file.deletingPathExtension().lastPathComponent
        database = try Database(path: file.path, readOnly: true)
        guard Self.hasExpectedSchema(database) else { throw LexiconFileError(path: file.path) }
        sources = try database.query(LEXICON_QUERIES.SOURCES) {
            DictionarySource(
                name: $0.text(0), license: $0.text(1), licenseURL: $0.text(2), url: $0.text(3), downloadedOn: $0.text(4))
        }
    }

    private static func hasExpectedSchema(_ database: Database) -> Bool {
        let version = try? database.query(LEXICON_QUERIES.VERSION) { $0.integer(0) }.first
        return version == Lexicon.SCHEMA_VERSION && LEXICON_QUERIES.NEEDING_TABLES.allSatisfy { (try? database.run($0)) != nil }
    }

    var isWhole: Bool { (try? database.query(LEXICON_QUERIES.CHECK) { $0.text(0) }) == [LEXICON_QUERIES.CHECK_PASSED] }

    func matches(_ form: String) -> [LexiconMatch] {
        rows(LEXICON_QUERIES.ENTRIES, form) { row in
            let entry = LexiconEntry(
                id: row.integer(0), language: language, headword: row.text(1), reading: row.text(2), partOfSpeech: row.text(3),
                senses: row.text(4).split(separator: "\n").map(String.init))
            return LexiconMatch(entry: entry, isInflected: row.integer(5) == 1, rank: row.integer(6))
        }
    }

    func headwords(containing form: String) -> [String] {
        rows(LEXICON_QUERIES.HEADWORDS, form) { $0.text(0) }
    }

    func japaneseHeadwords(of form: String) -> [LexiconHeadword] {
        rows(LEXICON_QUERIES.JAPANESE_HEADWORDS, form) { row in
            LexiconHeadword(
                id: row.integer(0), headword: row.text(1), partsOfSpeech: row.text(2).split(separator: "\n").map(String.init),
                priority: Int(row.integer(3)))
        }
    }

    private func rows<T>(_ sql: String, _ form: String, _ transform: (Database.Row) -> T) -> [T] {
        try! database.query(sql, [.text(form.folded)], transform)
    }
}
