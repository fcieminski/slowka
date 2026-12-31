import Foundation
import Lexicon
import WordModel

extension DictionaryContents {
    func write(to file: URL) throws {
        let database = try Database(path: file.path)
        try database.transaction {
            try database.execute(DICTIONARY_QUERIES.SCHEMA)
            try database.execute(DICTIONARY_QUERIES.setVersion(Lexicon.SCHEMA_VERSION))
            try writeSources(to: database)
            try writePartsOfSpeech(to: database)
            try writeEntries(to: database)
            try writeForms(to: database)
        }
        try database.execute(DICTIONARY_QUERIES.FINISH)
    }

    private func writeSources(to database: Database) throws {
        for (source, date) in downloadDates {
            let details = Source.DETAILS[source]!
            try database.run(
                DICTIONARY_QUERIES.INSERT_SOURCE,
                [
                    .integer(Int64(source.rawValue)), .text(details.name), .text(details.license), .text(details.licenseURL),
                    .text(details.url), .text(date),
                ])
        }
    }

    private func writePartsOfSpeech(to database: Database) throws {
        for (partOfSpeech, number) in partsOfSpeech {
            try database.run(
                DICTIONARY_QUERIES.INSERT_PART_OF_SPEECH,
                [
                    .integer(Int64(number)), .text(partOfSpeech.label),
                    .text(partOfSpeech.jmdictNames.joined(separator: "\n")),
                ])
        }
    }

    private func writeEntries(to database: Database) throws {
        for (index, entry) in entries.enumerated() {
            try database.run(
                DICTIONARY_QUERIES.INSERT_ENTRY,
                [
                    .integer(Int64(index + 1)), .text(entry.key.headword), .text(entry.reading),
                    .integer(Int64(entry.partOfSpeech)), .integer(Int64(entry.source.rawValue)),
                    .text(entry.senses.joined(separator: "\n")), .integer(Int64(entry.priority)),
                ])
        }
    }

    private func writeForms(to database: Database) throws {
        for ranked in rankedForms {
            try database.run(
                DICTIONARY_QUERIES.INSERT_FORM,
                [
                    .text(ranked.text), .integer(Int64(ranked.rank)), .integer(Int64(ranked.entry)),
                    .integer(ranked.form.isInflected ? 1 : 0), SQLValue(ranked.form.headword), SQLValue(ranked.form.reading),
                ])
        }
    }
}

extension SQLValue {
    fileprivate init(_ text: String?) { self = text.map { .text($0) } ?? .null }
}
