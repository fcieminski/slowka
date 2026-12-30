import Foundation
import WordModel

extension Database {
    func createWordTables() throws {
        try execute(WORD_QUERIES.SCHEMA)
        if try !hasLearnedColumn() { try transaction { try execute(WORD_QUERIES.ADD_LEARNED) } }
        try createChangeTable()
    }

    private func hasLearnedColumn() throws -> Bool {
        try query(WORD_QUERIES.VERSION) { $0.integer(0) }[0] >= WORD_QUERIES.VERSION_WITH_LEARNED
    }

    func verifyIntegrity() throws {
        let problem = try query(WORD_QUERIES.CHECK) { $0.text(0) }.first { $0 != WORD_QUERIES.CHECK_PASSED }
        if let problem { throw DatabaseError(message: problem, isDamage: true) }
        try run(WORD_QUERIES.REQUIRE_TABLE)
    }

    func sizeInBytes() throws -> Int { Int(try query(WORD_QUERIES.SIZE_IN_BYTES) { $0.integer(0) }[0]) }

    func wordCount() throws -> Int { Int(try query(WORD_QUERIES.COUNT) { $0.integer(0) }[0]) }

    func words() throws -> [Word] {
        try query(hasLearnedColumn() ? WORD_QUERIES.ALL : WORD_QUERIES.ALL_BEFORE_LEARNED, [], Self.word)
    }

    func word(sameAs word: Word) throws -> Word? { try query(WORD_QUERIES.SAME, Self.key(word), Self.word).first }

    func insert(_ word: Word) throws { try run(WORD_QUERIES.INSERT, Self.values(word)) }

    func update(_ word: Word) throws { try run(WORD_QUERIES.UPDATE, Self.values(word)) }

    func setLearned(_ isLearned: Bool, for word: Word) throws {
        try run(WORD_QUERIES.SET_LEARNED, [.integer(isLearned ? 1 : 0)] + Self.id(word))
    }

    func delete(_ word: Word) throws { try run(WORD_QUERIES.DELETE, Self.id(word)) }

    func deletedID(sameAs word: Word) throws -> UUID? {
        try query(WORD_QUERIES.DELETED_ID, Self.key(word)) { UUID(uuidString: $0.text(0)) }.first ?? nil
    }

    func rememberDeleted(_ word: Word) throws { try run(WORD_QUERIES.REMEMBER_DELETED, Self.id(word)) }

    func rememberDeletedElsewhere(_ word: Word) throws {
        try run(WORD_QUERIES.REMEMBER_DELETED_ELSEWHERE, Self.key(word) + Self.id(word))
    }

    func forgetDeleted(_ word: Word) throws { try run(WORD_QUERIES.FORGET_DELETED, Self.id(word)) }

    func deletedRows() throws -> [[SQLValue]] {
        try query(WORD_QUERIES.ALL_DELETED) { [.text($0.text(0)), .text($0.text(1)), .text($0.text(2)), .text($0.text(3))] }
    }

    func addDeleted(_ row: [SQLValue]) throws { try run(WORD_QUERIES.ADD_DELETED, row) }

    private static func id(_ word: Word) -> [SQLValue] { [.text(word.id.uuidString)] }

    private static func key(_ word: Word) -> [SQLValue] { [.text(word.language), .text(word.headword), .text(word.reading)] }

    private static func values(_ word: Word) -> [SQLValue] {
        [
            .text(word.id.uuidString),
            .text(word.language),
            .text(word.headword),
            .text(word.reading),
            .text(word.surface),
            .text(word.partOfSpeech),
            .text(word.meaning),
            .text(word.meaningSource.rawValue),
            .text(word.sentence),
            .text(word.origin),
            .integer(word.needsReview ? 1 : 0),
            .text(word.spokenForm.rawValue),
            .real(word.createdAt.timeIntervalSince1970),
            .real(word.modifiedAt.timeIntervalSince1970),
            .integer(word.isLearned ? 1 : 0),
        ]
    }

    static func word(_ row: Row) -> Word {
        Word(
            id: UUID(uuidString: row.text(0)) ?? UUID(),
            language: row.text(1),
            headword: row.text(2),
            reading: row.text(3),
            surface: row.text(4),
            partOfSpeech: row.text(5),
            meaning: row.text(6),
            meaningSource: MeaningSource(rawValue: row.text(7)) ?? .user,
            sentence: row.text(8),
            origin: row.text(9),
            needsReview: row.integer(10) == 1,
            isLearned: row.integer(14) == 1,
            spokenForm: SpokenForm(rawValue: row.text(11)) ?? .written,
            createdAt: Date(timeIntervalSince1970: row.real(12)),
            modifiedAt: Date(timeIntervalSince1970: row.real(13)))
    }
}
