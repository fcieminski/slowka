import WordModel

struct LexiconDatabase: Sendable {
    private let database: Database
    let sources: [DictionarySource]

    init(path: String) throws {
        database = try Database(path: path, readOnly: true)
        guard Self.hasExpectedSchema(database) else { throw LexiconFileError(path: path) }
        sources = try database.query(LEXICON_QUERIES.SOURCES) {
            DictionarySource(
                name: $0.text(0), license: $0.text(1), licenseURL: $0.text(2), url: $0.text(3), downloadedOn: $0.text(4))
        }
    }

    private static func hasExpectedSchema(_ database: Database) -> Bool {
        let version = try? database.query(LEXICON_QUERIES.VERSION) { $0.integer(0) }.first
        return version == SCHEMA_VERSION && LEXICON_QUERIES.NEEDING_TABLES.allSatisfy { (try? database.run($0)) != nil }
    }

    func matches(_ form: String, language: String) -> [LexiconMatch] {
        rows(LEXICON_QUERIES.ENTRIES, [.text(Self.fold(form)), .text(language)]) { row in
            let entry = LexiconEntry(
                id: row.integer(0), language: language, headword: row.text(1), reading: row.text(2), partOfSpeech: row.text(3),
                senses: row.text(4).split(separator: "\n").map(String.init))
            return LexiconMatch(entry: entry, isInflected: row.integer(5) == 1, rank: row.integer(6))
        }
    }

    func headwords(containing form: String) -> [(language: String, headword: String)] {
        rows(LEXICON_QUERIES.LANGUAGES, [.text(Self.fold(form))]) { ($0.text(0), $0.text(1)) }
    }

    func japaneseHeadwords(of form: String) -> [LexiconHeadword] {
        rows(LEXICON_QUERIES.JAPANESE_HEADWORDS, [.text(Self.fold(form)), .text(LANGUAGE_CODES.JAPANESE)]) { row in
            LexiconHeadword(
                id: row.integer(0), headword: row.text(1), partsOfSpeech: row.text(2).split(separator: "\n").map(String.init),
                priority: Int(row.integer(3)))
        }
    }

    static func fold(_ text: String) -> String {
        let small = text.precomposedStringWithCompatibilityMapping.lowercased().precomposedStringWithCompatibilityMapping
        return String(String.UnicodeScalarView(small.unicodeScalars.filter { !IGNORED_SCALARS.contains($0) }))
            .replacing("’", with: "'")
    }

    private func rows<T>(_ sql: String, _ values: [SQLValue], _ transform: (Database.Row) -> T) -> [T] {
        try! database.query(sql, values, transform)
    }
}
