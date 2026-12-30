import Foundation
import Sync
import TestSupport
import WordModel
import WordStore

@MainActor
final class TestServer {
    private var folder = TemporaryFolder()
    private(set) var run = UUID()
    private(set) var store: WordStore
    var isReachable = true
    private(set) var requests: [SyncRequest] = []
    private(set) var replies: [SyncReply] = []

    init() throws { store = try WordStore(folder: folder.url) }

    init(copyOf backup: WordBackup) throws {
        try FileManager.default.copyItem(at: backup.file, to: folder.url.appending(path: "slowka.sqlite"))
        store = try WordStore(folder: folder.url)
    }

    func restart() { run = UUID() }

    func replaceStore(with other: TestServer) {
        folder = other.folder
        store = other.store
        restart()
    }

    func answer(_ request: SyncRequest) throws -> SyncReply {
        guard isReachable else { throw SyncError.unreachable }
        let sent = try SyncJSON.decoder.decode(SyncRequest.self, from: SyncJSON.encoder.encode(request))
        let answer = try store.answer(sent, serverRun: run)
        let reply = try SyncJSON.decoder.decode(SyncReply.self, from: SyncJSON.encoder.encode(answer))
        requests.append(sent)
        replies.append(reply)
        return reply
    }
}

@MainActor
final class TestDevice {
    private let folder = TemporaryFolder()
    let store: WordStore
    private let server: TestServer
    private var session: SyncSession

    init(_ server: TestServer) throws {
        self.server = server
        store = try WordStore(folder: folder.url)
        session = SyncSession(store: store, exchange: server.answer)
    }

    func restart() { session = SyncSession(store: store, exchange: server.answer) }

    func sync() async throws { try await session.run() }

    var headwords: [String] { get throws { try store.words().map(\.headword).sorted() } }

    func word(_ headword: String) throws -> Word? { try store.words().first { $0.headword == headword } }

    func change(_ headword: String, _ edit: (inout Word) -> Void) throws {
        guard var word = try word(headword) else { return }
        edit(&word)
        try store.update(word)
    }
}
