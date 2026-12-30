import Foundation
import Testing
import WordModel
import WordStore

@testable import SlowkaServer

@Suite struct BackupTests {
    let folder = TestFolder()
    let restored = TestFolder()

    private func pack(_ folder: URL) throws -> Data {
        let file = FileManager.default.temporaryDirectory.appending(path: "slowka-copy-\(UUID().uuidString)")
        FileManager.default.createFile(atPath: file.path, contents: nil)
        defer { try? FileManager.default.removeItem(at: file) }
        try ServerBackup(of: folder).pack(into: FileHandle(forWritingTo: file))
        return try Data(contentsOf: file)
    }

    private func contents(_ folder: URL) throws -> Set<String> {
        Set(try FileManager.default.subpathsOfDirectory(atPath: folder.path))
    }

    private func word(_ text: String) -> Word { Word(language: LANGUAGE_CODES.ENGLISH, headword: text) }

    @Test func copyHoldsAccountsAndWordsOfEveryPerson() async throws {
        let server = try ServerApplication.forTests(in: folder)
        let accounts = [try await server.account(), try await server.account(TEST_ACCOUNT.OTHER_EMAIL)]
        let words = [word("bicycle"), word("tram")]
        for (account, word) in zip(accounts, words) {
            _ = try await server.stores.change(account.id) { try $0.add(word) }
        }

        try restored.unpack(try pack(folder.url))

        let copy = try ServerApplication.forTests(in: restored)
        for (account, word) in zip(accounts, words) {
            #expect(try copy.accounts.store.account(email: account.email)?.id == account.id)
            #expect(try await copy.stores.store(of: account.id).words().map(\.headword) == [word.headword])
        }
    }

    @Test func copyLeavesOutDailyCopiesAndDeletedAccounts() async throws {
        let server = try ServerApplication.forTests(in: folder)
        let account = try await server.account()
        let deleted = try await server.account(TEST_ACCOUNT.OTHER_EMAIL)
        let word = word("bicycle")
        for id in [account.id, deleted.id] { _ = try await server.stores.change(id) { try $0.add(word) } }
        try server.accounts.store.delete(deleted)

        try restored.unpack(try pack(folder.url))

        let words = "\(ServerApplication.WORDS_FOLDER)/\(account.id)"
        #expect(
            try contents(restored.url) == [
                AccountStore.FILES.DATABASE, ServerApplication.WORDS_FOLDER, words, "\(words)/slowka.sqlite",
            ])
    }

    @Test func restoredCopySignsEveryoneOutAndForgetsCodes() async throws {
        let server = try ServerApplication.forTests(in: folder)
        let token = try await server.token()
        let code = try server.accounts.store.createCode(for: Email(TEST_ACCOUNT.OTHER_EMAIL)!)

        try restored.unpack(try pack(folder.url))

        #expect(try server.accounts.store.session(token: token) != nil)
        let copy = try Data(contentsOf: restored.url.appending(path: AccountStore.FILES.DATABASE))
        #expect(copy.range(of: Data(TEST_ACCOUNT.EMAIL.utf8)) != nil)
        for secret in [Secret.hash(token), Secret.codeHash(code.text), TEST_ACCOUNT.OTHER_EMAIL] {
            #expect(copy.range(of: Data(secret.utf8)) == nil)
        }
    }

    @Test func damagedListIsNamed() async throws {
        let server = try ServerApplication.forTests(in: folder)
        let account = try await server.account()
        let words = WordStore.file(in: folder.url.appending(path: "\(ServerApplication.WORDS_FOLDER)/\(account.id)"))
        try FileManager.default.createDirectory(at: words.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("damaged".utf8).write(to: words)

        let error = #expect(throws: UnreadableDatabaseError.self) { try pack(folder.url) }
        #expect(error?.errorDescription?.contains(account.id) == true)
    }

    @Test func leftoverOfInterruptedCopyIsReplaced() async throws {
        let server = try ServerApplication.forTests(in: folder)
        _ = try await server.account()
        let leftover = folder.url.appending(path: ServerBackup.UNFINISHED_COPY)
        try FileManager.default.createDirectory(at: leftover, withIntermediateDirectories: true)
        try Data("old".utf8).write(to: leftover.appending(path: "old.sqlite"))

        try restored.unpack(try pack(folder.url))

        #expect(try contents(restored.url) == [AccountStore.FILES.DATABASE])
        #expect(!FileManager.default.fileExists(atPath: leftover.path))
    }

    @Test func folderWithoutAccountsIsNotSavedAsEmptyCopy() throws {
        #expect(throws: NoAccountsError.self) { try pack(folder.url) }
        #expect(!FileManager.default.fileExists(atPath: folder.url.path))
    }

    @Test func serverWithoutAccountsIsNotSavedAsEmptyCopy() throws {
        _ = try ServerApplication.forTests(in: folder)
        #expect(throws: NoAccountsError.self) { try pack(folder.url) }
        #expect(try !contents(folder.url).contains(ServerBackup.UNFINISHED_COPY))
    }

    @Test func unfinishedCopyIsReportedAndDeleted() async throws {
        let server = try ServerApplication.forTests(in: folder)
        _ = try await server.account()
        let readOnly = FileHandle(forReadingAtPath: "/dev/null")!
        #expect(throws: UnfinishedBackupError.self) { try ServerBackup(of: folder.url).pack(into: readOnly) }
        #expect(try !contents(folder.url).contains(ServerBackup.UNFINISHED_COPY))
    }
}
