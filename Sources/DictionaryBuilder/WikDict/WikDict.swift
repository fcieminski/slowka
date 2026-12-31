import Foundation
import WordModel

public enum WikDict {
    static func add(_ file: URL, to wiktionary: WiktionaryImport) throws {
        for (key, senses) in try missingWords(in: file, wiktionary) {
            wiktionary.addWord(key, senses: senses, source: .wikDict)
        }
    }

    private static func missingWords(
        in file: URL, _ wiktionary: WiktionaryImport
    ) throws -> [(key: WordKey, senses: [String])] {
        let rows = try translations(in: file).filter { !wiktionary.knows($0.key.headword) }
        let senses = Dictionary(grouping: rows, by: \.key).mapValues { $0.map(\.sense) }
        return rows.map(\.key).unique(by: \.self).map { ($0, senses[$0]!) }
    }

    private static func translations(in file: URL) throws -> [(key: WordKey, sense: String)] {
        do {
            return try Database(path: file.path, readOnly: true).query(WIKDICT_QUERIES.TRANSLATIONS) { row in
                let key = WordKey(headword: row.text(0), label: label(of: row.text(1)))
                return (key, row.text(2).replacing(TRANSLATION_SEPARATOR, with: ", "))
            }
        } catch is DatabaseError {
            throw DictionaryError.damaged
        }
    }

    private static func label(of identifier: String) -> String {
        let parts = identifier.components(separatedBy: PART_SEPARATOR)
        guard parts.count > 1 else { return "" }
        let name = parts[1].lowercased()
        return LABELS[name] ?? name.split(separator: WORD_SEPARATOR).first.flatMap { LABELS[String($0)] } ?? ""
    }
}
