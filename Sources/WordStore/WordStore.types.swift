import Foundation
import WordModel

public enum WordStoreError: LocalizedError {
    case duplicate(Word)
    case unreadable(file: URL, details: String, isDamaged: Bool)

    public var errorDescription: String? {
        switch self {
        case .duplicate(let word): "Masz już słowo „\(word.headword)” w tym języku."
        case .unreadable: "Nie udało się otworzyć pliku z Twoimi słowami."
        }
    }

    public var recoverySuggestion: String? {
        guard case .unreadable(let file, let details, let isDamaged) = self else { return nil }
        return """
            Plik „\(file.lastPathComponent)” jest \(isDamaged ? "uszkodzony" : "teraz niedostępny") (\(details)). \
            \(APP.NAME) nic w nim nie zmieniło.

            \(isDamaged ? ADVICE.DAMAGED : ADVICE.UNAVAILABLE)

            Folder: \(file.deletingLastPathComponent().path)
            """
    }
}

public enum AddResult: Sendable {
    case added(Word)
    case existing(Word, gainedSentence: Bool)

    public var word: Word {
        switch self {
        case .added(let word), .existing(let word, _): word
        }
    }
}

public struct WordBackup: Identifiable, Hashable, Sendable {
    public let file: URL
    public let savedAt: Date
    public let wordCount: Int
    public let kind: Kind
    public var id: URL { file }
}

extension WordBackup {
    public enum Kind: String, CaseIterable, Sendable {
        case daily = "words-"
        case beforeRestore = "before-restore-"
        case beforeSync = "before-sync-"
    }
}

public struct WordChange: Hashable, Codable, Sendable {
    public let word: Word
    public let textAt: Date
    public let learnedAt: Date
    public let reviewAt: Date
    public let isDeleted: Bool

    public var changedAt: Date { max(textAt, learnedAt, reviewAt) }

    public init(word: Word, textAt: Date, learnedAt: Date, reviewAt: Date, isDeleted: Bool) {
        self.word = word
        self.textAt = textAt
        self.learnedAt = learnedAt
        self.reviewAt = reviewAt
        self.isDeleted = isDeleted
    }

    public init(word: Word, changedAt: Date, isDeleted: Bool) {
        self.init(word: word, textAt: changedAt, learnedAt: changedAt, reviewAt: changedAt, isDeleted: isDeleted)
    }
}
