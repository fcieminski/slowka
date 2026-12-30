import Foundation
import WordModel

extension WordStore {
    public func revision() throws -> Int64 { try database.revision() }

    public func changes(after revision: Int64) throws -> [WordChange] { try database.changes(after: revision) }

    public func merge(_ changes: [WordChange]) throws {
        try database.transaction {
            let news = try changes.compactMap { change in
                guard let mine = try database.change(of: change.word.id) else { return change }
                return change.merged(with: mine)
            }
            for change in news { try database.delete(change.word) }
            for change in news { try change.isDeleted ? acceptDeletion(change) : acceptWord(change) }
        }
    }

    private func acceptDeletion(_ change: WordChange) throws {
        if !change.word.headword.isEmpty { try database.rememberDeletedElsewhere(change.word) }
        try database.setTimes(of: change)
    }

    private func acceptWord(_ change: WordChange) throws {
        var accepted = change
        if let same = try database.word(sameAs: change.word), let other = try database.change(of: same.id) {
            accepted = change.joined(with: other)
            try database.delete(same)
            for word in [change.word, same] {
                try database.setTimes(of: WordChange(word: word, changedAt: accepted.changedAt, isDeleted: true))
            }
        }
        try insert(accepted.word)
        try database.setTimes(of: accepted)
    }
}
