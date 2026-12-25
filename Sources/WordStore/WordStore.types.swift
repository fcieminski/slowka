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
            Słówka nic w nim nie zmieniły.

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
    public let isFromBeforeRestore: Bool
    public var id: URL { file }
}

extension BackupFolder {
    enum Kind: String {
        case daily = "words-"
        case beforeRestore = "before-restore-"
    }
}
