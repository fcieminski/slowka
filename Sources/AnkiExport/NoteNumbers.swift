import Foundation
import WordModel

struct NoteNumbers {
    private var usedIDs: Set<Int64> = []
    private var lastPositions: [String: Int64] = [:]

    mutating func id(of word: Word) -> Int64 {
        let milliseconds = Int64(word.createdAt.timeIntervalSince1970 * 1000)
        let shift = Int64(word.id.uuidString.stableNumber % Self.SPREAD_MILLISECONDS)
        var id = (milliseconds - shift) / Self.MAX_CARDS_PER_NOTE * Self.MAX_CARDS_PER_NOTE
        while !usedIDs.insert(id).inserted { id += Self.MAX_CARDS_PER_NOTE }
        return id
    }

    mutating func position(of note: AnkiNote) -> Int64 {
        let seconds = note.word.createdAt.timeIntervalSince1970 - Self.FIRST_POSITION_TIME
        let next = lastPositions[note.languageName, default: 0] + 1
        let position = max(next, Int64(seconds / Self.SECONDS_PER_POSITION))
        lastPositions[note.languageName] = position
        return position
    }
}
