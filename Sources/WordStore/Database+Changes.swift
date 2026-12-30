import Foundation
import WordModel

extension Database {
    func createChangeTable() throws { try execute(CHANGE_QUERIES.SCHEMA) }

    func revision() throws -> Int64 { try query(CHANGE_QUERIES.REVISION) { $0.integer(0) }[0] }

    func changes(after revision: Int64) throws -> [WordChange] {
        try query(CHANGE_QUERIES.WORDS_AFTER, [.integer(revision)], Self.changedWord)
            + query(CHANGE_QUERIES.DELETIONS_AFTER, [.integer(revision)], Self.deletion)
    }

    func change(of id: UUID) throws -> WordChange? {
        let id = SQLValue.text(id.uuidString)
        return try query(CHANGE_QUERIES.WORD, [id], Self.changedWord).first
            ?? query(CHANGE_QUERIES.DELETION, [id], Self.deletion).first
    }

    func setTimes(of change: WordChange) throws {
        let times = [change.textAt, change.learnedAt, change.reviewAt].map { SQLValue.real($0.timeIntervalSince1970) }
        try run(CHANGE_QUERIES.SET_TIMES, [.text(change.word.id.uuidString)] + times)
    }

    private static func changedWord(_ row: Row) -> WordChange {
        WordChange(word: word(row), textAt: time(row, 15), learnedAt: time(row, 16), reviewAt: time(row, 17), isDeleted: false)
    }

    private static func deletion(_ row: Row) -> WordChange {
        let time = time(row, 4)
        let word = Word(
            id: UUID(uuidString: row.text(0)) ?? UUID(), language: row.text(1), headword: row.text(2), reading: row.text(3),
            createdAt: time, modifiedAt: time)
        return WordChange(word: word, changedAt: time, isDeleted: true)
    }

    private static func time(_ row: Row, _ column: Int32) -> Date { Date(timeIntervalSince1970: row.real(column)) }
}
