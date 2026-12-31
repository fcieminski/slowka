import Foundation
import Sync
import TestSupport
import Testing
import WordModel
import WordStore

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct SyncModelTests {
    private static let CONNECTION = SyncConnection(
        server: URL(string: "http://192.168.1.20:4280")!, email: "ala@example.com", token: "token")
    private static let PASSWORD = "zielony rower"

    private let folder = TemporaryFolder()
    private let serverFolder = TemporaryFolder()
    private let server: WordStore
    private var file: URL { folder.url.appending(path: "connection.json") }

    init() throws { server = try WordStore(folder: serverFolder.url) }

    private func connectedModel(_ words: Word...) throws -> AppModel {
        try Self.CONNECTION.save(to: file)
        let model = try AppModel.forTests(in: folder, words: words)
        let run = UUID()
        model.sync.exchange = { [server] _, request in try server.answer(request, serverRun: run) }
        return model
    }

    private func waitUntil(_ condition: () throws -> Bool) async throws {
        for _ in 0..<50 where try !condition() { try await Task.sleep(for: .milliseconds(100)) }
    }

    @Test func nothingIsSentWithoutConnection() async throws {
        let model = try AppModel.forTests(in: folder)
        var requests = 0
        model.sync.exchange = { _, _ in
            requests += 1
            throw SyncError.unreachable
        }
        model.step { $0.add(Word(language: "en", headword: "go")) }
        model.sync.syncSoon()
        await model.sync.sync()
        try await Task.sleep(for: .milliseconds(1200))
        #expect(requests == 0 && model.sync.problem == nil)
    }

    @Test func ownWordIsSentSoon() async throws {
        let model = try connectedModel(Word(language: "en", headword: "go", meaning: "iść"))
        try await waitUntil { try !server.words().isEmpty }
        #expect(try server.words() == model.words)
    }

    @Test func receivedWordsKeepSelection() async throws {
        let model = try connectedModel(Word(language: "en", headword: "go"), Word(language: "en", headword: "house"))
        await model.sync.sync()
        let selected = try #require(model.word(where: "go"))
        model.selectedIDs = [selected.id]
        try server.add(Word(language: "en", headword: "tree"))
        await model.sync.sync()
        #expect(model.words.count == 3 && model.selectedIDs == [selected.id])
        try server.delete([selected])
        await model.sync.sync()
        #expect(model.words.count == 2 && model.selectedWord != nil)
        model.selectedIDs = []
        try server.add(Word(language: "en", headword: "lake"))
        await model.sync.sync()
        #expect(model.words.count == 3 && model.selectedIDs.isEmpty)
    }

    @Test func openWordStaysOpenAfterOwnEditTakesItOffTheList() async throws {
        let model = try connectedModel(
            Word(language: "en", headword: "go", needsReview: true), Word(language: "en", headword: "house", needsReview: true))
        model.open(.review)
        let open = try #require(model.selectedWord)
        model.step { $0.confirmLanguage(of: open) }
        await model.sync.sync()
        #expect(model.selectedIDs == [open.id])
        try server.add(Word(language: "en", headword: "tree"))
        await model.sync.sync()
        #expect(model.words.count == 3 && model.selectedIDs == [open.id])
    }

    @Test func ownEditIsTheSameAfterReadingFromFile() throws {
        let model = try AppModel.forTests(in: folder, words: [Word(language: "en", headword: "go")])
        model.step { $0.change($0.words[0]) { $0.meaning = "iść" } }
        #expect(try AppModel.forTests(in: folder).words == model.words)
    }

    @Test func wordJoinedWithOlderEntryStaysOpen() async throws {
        try server.add(Word(language: "en", headword: "go", createdAt: Date(timeIntervalSinceNow: -60)))
        let model = try connectedModel(Word(language: "en", headword: "house"), Word(language: "en", headword: "go"))
        let added = try #require(model.word(where: "go"))
        model.selectedIDs = [added.id]
        await model.sync.sync()
        #expect(model.selectedWord?.headword == "go" && model.selectedIDs != [added.id])
    }

    @Test func undoKeepsWhatWasChangedElsewhere() async throws {
        let model = try connectedModel(Word(language: "en", headword: "go", meaning: "iść"))
        model.step { $0.change($0.words[0]) { $0.meaning = "chodzić" } }
        await model.sync.sync()
        var word = try server.words()[0]
        word.sentence = "Let's go."
        try server.update(word)
        try server.setLearned(true, for: [word])
        await model.sync.sync()
        model.undoManager.undo()
        #expect(model.words[0].meaning == "iść" && model.words[0].sentence == "Let's go." && model.words[0].isLearned)
        model.undoManager.redo()
        #expect(model.words[0].meaning == "chodzić" && model.words[0].sentence == "Let's go.")
    }

    @Test func editDuringSlowExchangeWaitsForItsTurn() async throws {
        let model = try connectedModel()
        let fast = model.sync.exchange
        var isServerSlow = true
        model.sync.exchange = { connection, request in
            while isServerSlow { try await Task.sleep(for: .milliseconds(20)) }
            return try await fast(connection, request)
        }
        model.step { $0.add(Word(language: "en", headword: "go", meaning: "iść")) }
        try await waitUntil { model.sync.isWorking }
        model.step { $0.add(Word(language: "en", headword: "house", meaning: "dom")) }
        try await Task.sleep(for: .milliseconds(1200))
        #expect(model.sync.isWorking && model.sync.problem == nil)
        isServerSlow = false
        try await waitUntil { try server.words().count == 2 }
        #expect(try server.words().count == 2)
    }

    @Test func firstReceivedWordOpensItsTab() async throws {
        let model = try connectedModel()
        try server.add(Word(language: "ja", headword: "猫"))
        await model.sync.sync()
        #expect(model.tab == .language("ja") && model.selectedWord?.headword == "猫")
    }

    @Test func undoOfEditDoesNotBringBackWordDeletedElsewhere() async throws {
        let model = try connectedModel(Word(language: "en", headword: "go"))
        let word = try #require(model.words.first)
        model.step { $0.change(word) { $0.meaning = "iść" } }
        await model.sync.sync()
        try server.delete(server.words())
        await model.sync.sync()
        #expect(model.words.isEmpty)
        model.undoManager.undo()
        #expect(model.words.isEmpty)
    }

    @Test func problemDisappearsAfterNextExchange() async throws {
        let model = try connectedModel()
        let working = model.sync.exchange
        model.sync.exchange = { _, _ in throw SyncError.unreachable }
        await model.sync.sync()
        #expect(model.sync.problem == SyncError.unreachable.localizedDescription && model.sync.lastSync == nil)
        model.sync.exchange = working
        await model.sync.sync()
        #expect(model.sync.problem == nil && model.sync.lastSync != nil)
    }

    @Test func wordsReceivedBeforeServerStoppedAreShown() async throws {
        let model = try connectedModel()
        await model.sync.sync()
        try server.add(Word(language: "en", headword: "go"))
        let run = UUID()
        model.sync.exchange = { [server] _, request in
            if request.serverRun == run { throw SyncError.unreachable }
            return try server.answer(request, serverRun: run)
        }
        await model.sync.sync()
        #expect(model.sync.problem != nil && model.words.count == 1)
    }

    @Test func signedOutMacAsksForPasswordOnce() async throws {
        let model = try connectedModel()
        let failures = FailureLog(of: model)
        model.sync.exchange = { _, _ in throw SyncError.signedOut }
        await model.sync.sync()
        await model.sync.sync()
        #expect(failures.messages == [SyncError.signedOut.localizedDescription])
        #expect(model.sync.isSignedOut && model.sync.problem != nil)
        #expect(model.sync.address == Self.CONNECTION.server.absoluteString && model.sync.email == Self.CONNECTION.email)
        #expect(try AppModel.forTests(in: folder).sync.connection == Self.CONNECTION)
    }

    @Test func signedOutMacCanConnectAgainOrGiveUp() async throws {
        let model = try connectedModel()
        let working = model.sync.exchange
        model.sync.exchange = { _, _ in throw SyncError.signedOut }
        await model.sync.sync()
        model.sync.exchange = working
        model.sync.signIn = { SyncConnection(server: $0, email: $1, token: $2) }
        await model.sync.connect(to: model.sync.address, email: model.sync.email, password: Self.PASSWORD)
        #expect(!model.sync.isSignedOut && model.sync.problem == nil && model.sync.lastSync != nil)
        model.sync.exchange = { _, _ in throw SyncError.signedOut }
        model.sync.signOut = { _ in throw SyncError.signedOut }
        await model.sync.sync()
        await model.sync.disconnect()
        #expect(model.sync.connection == nil && !model.sync.isSignedOut && model.sync.problem == nil)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func connectionIsRememberedOnlyForItsOwner() throws {
        try Self.CONNECTION.save(to: file)
        let rights = try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int
        #expect(rights == 0o600)
        #expect(try AppModel.forTests(in: folder).sync.connection == Self.CONNECTION)
    }

    @Test func connectingSavesCopyAndJoinsLists() async throws {
        let model = try AppModel.forTests(in: folder, words: [Word(language: "en", headword: "go", meaning: "iść")])
        try server.add(Word(language: "en", headword: "house", meaning: "dom"))
        let run = UUID()
        model.sync.signIn = { server, email, password in
            #expect(password == Self.PASSWORD)
            return SyncConnection(server: server, email: email, token: Self.CONNECTION.token)
        }
        model.sync.exchange = { [server] _, request in try server.answer(request, serverRun: run) }
        await model.sync.connect(to: "192.168.1.20:4280", email: Self.CONNECTION.email, password: Self.PASSWORD)
        #expect(model.backups().contains { $0.kind == .beforeSync })
        #expect(try model.words.count == 2 && Set(server.words()) == Set(model.words))
        #expect(try AppModel.forTests(in: folder).sync.connection == Self.CONNECTION)
        #expect(try !String(contentsOf: file, encoding: .utf8).contains(Self.PASSWORD))
    }

    @Test func disconnectedMacSendsNothing() async throws {
        let model = try connectedModel()
        var signedOut: [SyncConnection] = []
        model.sync.signOut = { signedOut.append($0) }
        await model.sync.disconnect()
        #expect(model.sync.address == SYNC_API.USUAL_ADDRESS)
        model.step { $0.add(Word(language: "en", headword: "go")) }
        await model.sync.sync()
        #expect(try signedOut == [Self.CONNECTION] && server.words().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: file.path))
    }

    @Test func wrongAddressIsExplained() async throws {
        let model = try AppModel.forTests(in: folder)
        await model.sync.connect(to: "dwa słowa", email: Self.CONNECTION.email, password: Self.PASSWORD)
        #expect(model.sync.problem == SyncError.wrongAddress.localizedDescription && model.sync.connection == nil)
    }
}

extension AppModel {
    fileprivate func word(where headword: String) -> Word? { words.first { $0.headword == headword } }
}
