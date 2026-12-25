import Foundation
import WordModel

struct BackupFolder: Sendable {
    let url: URL

    init(in folder: URL) { url = folder.appending(path: FILES.FOLDER) }

    var isEmpty: Bool { files().isEmpty }

    func copies() -> [WordBackup] {
        files().compactMap { try? Self.backup(in: $0) }.sorted { $0.savedAt > $1.savedAt }
    }

    func save(_ database: Database, as kind: Kind) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let unfinished = url.appending(path: FILES.UNFINISHED)
        let copy = url.appending(path: Self.name(kind, at: Date()))
        try database.copy(to: unfinished)
        defer { try? FileManager.default.removeItem(at: unfinished) }
        try Data(contentsOf: unfinished).write(to: copy, options: .atomic)
        deleteOldest(kind, sparing: copy)
    }

    private static func backup(in file: URL) throws -> WordBackup? {
        let database = try Database(path: file.path, readOnly: true)
        try database.verifyIntegrity()
        guard let savedAt = try file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate else {
            return nil
        }
        return WordBackup(
            file: file, savedAt: savedAt, wordCount: try database.wordCount(), isFromBeforeRestore: isOwn(file, .beforeRestore))
    }

    private static func name(_ kind: Kind, at date: Date) -> String {
        kind.rawValue + (kind == .daily ? FileStamp.day(date) : FileStamp.dayAndTime(date)) + "." + FILES.EXTENSION
    }

    private static func isOwn(_ file: URL, _ kind: Kind) -> Bool {
        let pattern = "^\(kind.rawValue)\(FileStamp.PATTERN)\\.\(FILES.EXTENSION)$"
        return file.lastPathComponent.range(of: pattern, options: .regularExpression) != nil
    }

    private func deleteOldest(_ kind: Kind, sparing new: URL) {
        let others = files().filter { Self.isOwn($0, kind) && $0.lastPathComponent != new.lastPathComponent }
        let newestFirst = others.sorted { $0.lastPathComponent > $1.lastPathComponent }
        for file in newestFirst.dropFirst(LIMITS.COPIES_OF_KIND - 1) { try? FileManager.default.removeItem(at: file) }
    }

    private func files() -> [URL] {
        let all = try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.contentModificationDateKey])
        return (all ?? []).filter { $0.pathExtension == FILES.EXTENSION }
    }
}
