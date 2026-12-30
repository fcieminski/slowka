import Foundation
import WordStore

@MainActor
public final class SyncSession {
    private let store: WordStore
    private let exchange: (SyncRequest) async throws -> SyncReply
    private var serverRun: UUID?
    private var received: Int64 = 0
    private var sent: Int64 = 0

    public init(store: WordStore, exchange: @escaping (SyncRequest) async throws -> SyncReply) {
        self.store = store
        self.exchange = exchange
    }

    public func run() async throws {
        let revision = try store.revision()
        let reply = try await exchange(
            SyncRequest(serverRun: serverRun, after: received, changes: store.changes(after: sent)))
        let isServerRestarted = serverRun != nil && serverRun != reply.serverRun
        try store.merge(reply.changes)
        serverRun = reply.serverRun
        received = reply.revision
        sent = isServerRestarted ? 0 : revision
        if isServerRestarted { try await run() }
    }
}
