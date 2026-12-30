import Foundation
import WordModel

public final class WordStore: Sendable {
    let database: Database
    private let backupFolder: BackupFolder

    public static func file(in folder: URL) -> URL { folder.appending(path: FILES.DATABASE) }

    public init(folder: URL) throws {
        backupFolder = BackupFolder(in: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = Self.file(in: folder)
        let isNew = !FileManager.default.fileExists(atPath: file.path)
        do {
            database = try Database(path: file.path)
            if !isNew { try database.verifyIntegrity() }
            try database.createWordTables()
        } catch let error as DatabaseError {
            throw WordStoreError.unreadable(file: file, details: error.message, isDamaged: error.isDamage)
        }
    }

    public func words() throws -> [Word] { try database.words() }

    public func sizeInBytes() throws -> Int { try database.sizeInBytes() }

    public func transaction<Outcome>(_ work: () throws -> Outcome) throws -> Outcome { try database.transaction(work) }

    @discardableResult
    public func add(_ word: Word) throws -> AddResult {
        guard var known = try database.word(sameAs: word) else { return .added(try addNew(word)) }
        guard known.takeMissingSentence(from: word) else { return .existing(known, gainedSentence: false) }
        return .existing(try update(known), gainedSentence: true)
    }

    @discardableResult
    public func update(_ word: Word, changesCard: Bool = true) throws -> Word {
        if let other = try database.word(sameAs: word), other.id != word.id { throw WordStoreError.duplicate(other) }
        var changed = word
        if changesCard {
            changed.modifiedAt = max(Date(), word.modifiedAt.addingTimeInterval(CHANGE_TIME.STEP_IN_SECONDS))
        }
        try database.update(changed)
        return try database.word(sameAs: changed) ?? changed
    }

    public func setLearned(_ isLearned: Bool, for words: [Word]) throws {
        try database.transaction { for word in words { try database.setLearned(isLearned, for: word) } }
    }

    public func delete(_ words: [Word]) throws {
        try database.transaction { for word in words { try remove(word) } }
    }

    private func addNew(_ word: Word) throws -> Word {
        var added = word
        added.id = try database.deletedID(sameAs: word) ?? word.id
        try database.transaction { try insert(added) }
        return added
    }

    func insert(_ word: Word) throws {
        try database.insert(word)
        try database.forgetDeleted(word)
    }

    private func remove(_ word: Word) throws {
        try database.rememberDeleted(word)
        try database.delete(word)
    }
}

extension WordStore {
    public static func backupFolderURL(in folder: URL) -> URL { BackupFolder(in: folder).url }

    public static func backups(in folder: URL) -> [WordBackup] { BackupFolder(in: folder).copies() }

    public var hasBackups: Bool { !backupFolder.isEmpty }

    public func backups() -> [WordBackup] { backupFolder.copies() }

    public func backUp() throws {
        if try database.wordCount() > 0 { try backupFolder.save(database, as: .daily) }
    }

    public func backUpBeforeSync() throws {
        if try database.wordCount() > 0 { try backupFolder.save(database, as: .beforeSync) }
    }

    public func restore(_ backup: WordBackup) throws {
        let copy = try Database(path: backup.file.path, readOnly: true)
        try copy.verifyIntegrity()
        let saved = try copy.words()
        let deleted = try copy.deletedRows()
        let present = try words()
        guard saved != present else { return }
        if !present.isEmpty { try backupFolder.save(database, as: .beforeRestore) }
        let modificationDates = Dictionary(uniqueKeysWithValues: present.map { ($0.id, $0.modifiedAt) })
        let now = Date()
        try database.transaction {
            for word in present { try remove(word) }
            for var word in saved {
                if modificationDates[word.id] != word.modifiedAt { word.modifiedAt = now }
                try insert(word)
            }
            for row in deleted { try database.addDeleted(row) }
        }
    }

    public static func replaceDamagedFile(in folder: URL, with backup: WordBackup) throws {
        let files = FileManager.default
        let database = file(in: folder)
        let restored = folder.appending(path: FILES.RESTORED)
        let damaged = folder.appending(path: FILES.DAMAGED_PREFIX + FileStamp.dayAndTime(Date()) + FILES.DAMAGED_SUFFIX)
        try Database(path: backup.file.path, readOnly: true).copy(to: restored)
        try files.copyItem(at: database, to: damaged)
        for suffix in FILES.JOURNAL_SUFFIXES where files.fileExists(atPath: database.path + suffix) {
            try files.moveItem(atPath: database.path + suffix, toPath: damaged.path + suffix)
        }
        _ = try files.replaceItemAt(database, withItemAt: restored)
    }
}
