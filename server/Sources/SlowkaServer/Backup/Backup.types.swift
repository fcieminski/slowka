import Foundation

struct NoAccountsError: LocalizedError {
    let folder: URL

    var errorDescription: String? { "W folderze „\(folder.path)” nie ma żadnego konta." }
}

protocol FailedBackupError: LocalizedError {}

struct UnreadableDatabaseError: FailedBackupError {
    let file: URL
    let details: String

    var errorDescription: String? { "Nie da się skopiować pliku \(file.path): \(details)" }
}

struct UnfinishedBackupError: FailedBackupError {
    var errorDescription: String? { "Kopia nie zapisała się w całości." }
}
