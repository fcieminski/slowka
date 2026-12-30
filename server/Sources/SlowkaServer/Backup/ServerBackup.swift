import Foundation
import WordModel
import WordStore

public struct ServerBackup: Sendable {
    private let folder: URL
    private let copy: URL

    public init(of folder: URL) {
        self.folder = folder
        copy = folder.appending(path: Self.UNFINISHED_COPY)
    }

    func packToFile() throws -> FileHandle {
        let archive = folder.appending(path: UUID().uuidString)
        try Data().write(to: archive)
        let file = try FileHandle(forUpdating: archive)
        try FileManager.default.removeItem(at: archive)
        try pack(into: file)
        return file
    }

    public func pack(into output: FileHandle) throws {
        guard FileManager.default.fileExists(atPath: Self.accounts(in: folder).path) else {
            throw NoAccountsError(folder: folder)
        }
        let lock = try FolderLock(folder)
        defer { lock.release() }
        try? FileManager.default.removeItem(at: copy)
        defer { try? FileManager.default.removeItem(at: copy) }
        try copyDatabases()
        try Self.archive(copy, into: output)
    }

    private func copyDatabases() throws {
        try FileManager.default.createDirectory(at: copy, withIntermediateDirectories: false)
        try Self.copy(Self.accounts(in: folder), to: Self.accounts(in: copy))
        let accounts = try Database(path: Self.accounts(in: copy).path)
        try accounts.execute(ACCOUNT_QUERIES.SIGN_EVERYONE_OUT)
        let ids = try accounts.query(ACCOUNT_QUERIES.ACCOUNT_IDS) { $0.text(0) }
        guard !ids.isEmpty else { throw NoAccountsError(folder: folder) }
        for id in ids {
            let words = WordStore.file(in: Self.words(of: id, in: folder))
            guard FileManager.default.fileExists(atPath: words.path) else { continue }
            let copied = Self.words(of: id, in: copy)
            try FileManager.default.createDirectory(at: copied, withIntermediateDirectories: true)
            try Self.copy(words, to: WordStore.file(in: copied))
        }
    }

    private static func copy(_ database: URL, to file: URL) throws {
        do {
            try Database(path: database.path).copy(to: file)
        } catch let error as DatabaseError {
            throw UnreadableDatabaseError(file: database, details: error.message)
        }
    }

    private static func archive(_ folder: URL, into output: FileHandle) throws {
        let tar = Process()
        tar.executableURL = ARCHIVER.PROGRAM
        tar.arguments = ARCHIVER.arguments(for: folder)
        tar.environment = ProcessInfo.processInfo.environment.merging(ARCHIVER.ENVIRONMENT) { $1 }
        tar.standardOutput = output
        try tar.run()
        tar.waitUntilExit()
        guard tar.terminationStatus == EXIT_SUCCESS else { throw UnfinishedBackupError() }
    }

    private static func accounts(in folder: URL) -> URL { folder.appending(path: AccountStore.FILES.DATABASE) }

    private static func words(of accountID: String, in folder: URL) -> URL {
        folder.appending(path: ServerApplication.WORDS_FOLDER).appending(path: accountID)
    }
}
