import Foundation
import WordModel

struct AnkiCollection {
    private let database: Database
    private let options: AnkiOptions

    init(file: URL, options: AnkiOptions) throws {
        database = try Database(path: file.path)
        self.options = options
        try database.execute(ANKI_QUERIES.CREATE_TABLES)
    }

    func write(_ notes: [AnkiNote]) throws {
        var numbers = NoteNumbers()
        try database.transaction {
            try insertSettings(languageNames: Set(notes.map(\.languageName)))
            for note in notes.sorted(by: { $0.word.createdAt < $1.word.createdAt }) {
                try insert(note, id: numbers.id(of: note.word), position: numbers.position(of: note))
            }
        }
    }

    private func insertSettings(languageNames: Set<String>) throws {
        let decks = languageNames.map(AnkiDeck.init(languageName:)) + [.DEFAULT]
        try database.run(
            ANKI_QUERIES.INSERT_COLLECTION,
            [
                .integer(NoteType.MODIFIED_AT),
                .text(json([String(NoteType.ID): NoteType.json])),
                .text(json(Dictionary(uniqueKeysWithValues: decks.map { (String($0.id), $0.json) }))),
                .text(json([String(AnkiDeck.DEFAULT_PRESET_ID): AnkiDeck.defaultPreset])),
            ])
    }

    private func insert(_ note: AnkiNote, id: Int64, position: Int64) throws {
        let content = NoteContent(note: note, options: options)
        let modifiedAt = try modificationTime(of: note)
        try database.run(
            ANKI_QUERIES.INSERT_NOTE,
            [
                .integer(id),
                .text(note.word.id.uuidString.lowercased()),
                .integer(NoteType.ID),
                .integer(modifiedAt),
                .text(content.joined),
                .text(note.word.headword),
            ])
        for template in 0..<content.cardCount {
            try database.run(
                ANKI_QUERIES.INSERT_CARD,
                [
                    .integer(id + template),
                    .integer(id),
                    .integer(AnkiDeck(languageName: note.languageName).id),
                    .integer(template),
                    .integer(modifiedAt),
                    .integer(position),
                ])
        }
    }

    private func modificationTime(of note: AnkiNote) throws -> Int64 {
        let recordedAt = try note.audio?.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
        let changedAt = max(note.word.modifiedAt, options.changedAt, recordedAt ?? .distantPast)
        return max(Int64(changedAt.timeIntervalSince1970), NoteType.MODIFIED_AT)
    }

    private func json(_ value: [String: Any]) throws -> String {
        String(decoding: try JSONSerialization.data(withJSONObject: value), as: UTF8.self)
    }
}
