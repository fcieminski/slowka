import Foundation
import TestSupport
import Testing
import WordModel
import WordStore

struct StoreFolder {
    private let temporary = TemporaryFolder()

    var url: URL { temporary.url }
    var database: URL { url.appending(path: "slowka.sqlite") }
    var journal: URL { url.appending(path: "slowka.sqlite-wal") }
    var backups: URL { url.appending(path: "backups") }

    func store() throws -> WordStore { try WordStore(folder: url) }

    func storeWithWord() throws -> WordStore {
        let store = try store()
        try store.add(Word(language: "en", headword: "go"))
        return store
    }

    func addManyWords() throws {
        let store = try store()
        for number in 0..<300 {
            try store.add(Word(language: "en", headword: "word \(number)", sentence: "A sentence with word \(number)."))
        }
    }

    static func makeVersionWithoutChanges(_ file: URL) throws {
        try Database(path: file.path).execute(
            """
            DROP TABLE word_change;
            DROP TRIGGER word_after_insert;
            DROP TRIGGER word_after_update;
            DROP TRIGGER word_after_delete;
            """)
    }

    static func makeVersionWithoutLearned(_ file: URL) throws {
        try makeVersionWithoutChanges(file)
        try Database(path: file.path).execute("ALTER TABLE word DROP COLUMN is_learned; PRAGMA user_version = 0")
    }

    func backupNames() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: backups.path).sorted() }
}

extension Data {
    static let DAMAGED = Data("damaged".utf8)

    mutating func erasePage() { replaceSubrange(10 * 4096..<11 * 4096, with: Data(count: 4096)) }
}

extension Trait where Self == ConditionTrait {
    static var needsFileLocks: Self {
        #if os(macOS)
            .enabled(if: true)
        #else
            .disabled("Only macOS can lock a file")
        #endif
    }
}

func setLocked(_ isLocked: Bool, _ file: URL) throws {
    try FileManager.default.setAttributes([.immutable: isLocked], ofItemAtPath: file.path)
}
