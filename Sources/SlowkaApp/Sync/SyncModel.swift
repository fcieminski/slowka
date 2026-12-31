import Foundation
import Observation
import Sync
import WordStore

@Observable
final class SyncModel {
    var address = SYNC_API.USUAL_ADDRESS
    var email = ""
    private(set) var connection: SyncConnection?
    private(set) var lastSync: Date?
    private(set) var problem: String?
    private(set) var isWorking = false
    private var session: SyncSession?

    var isSignedOut: Bool { connection != nil && session == nil }

    @ObservationIgnored var receiveWords: () -> Void = {}
    @ObservationIgnored var reportSignedOut: (String) -> Void = { _ in }
    @ObservationIgnored var signIn: (URL, String, String) async throws -> SyncConnection = {
        try await SyncClient.signIn(to: $0, email: $1, password: $2)
    }
    @ObservationIgnored var signOut: (SyncConnection) async throws -> Void = { try await SyncClient(connection: $0).signOut() }
    @ObservationIgnored var exchange: (SyncConnection, SyncRequest) async throws -> SyncReply = {
        try await SyncClient(connection: $0).exchange($1)
    }
    @ObservationIgnored private let store: WordStore
    @ObservationIgnored private let file: URL
    @ObservationIgnored private var nextSync: Task<Void, any Error>?

    init(store: WordStore, folder: URL) {
        self.store = store
        file = folder.appending(path: FILES.CONNECTION)
        if let saved = SyncConnection.load(from: file) { use(saved) }
    }

    func keepSyncing() async {
        while !Task.isCancelled {
            await sync()
            try? await Task.sleep(for: TIMES.BETWEEN_SYNCS)
        }
    }

    func syncSoon() {
        guard session != nil else { return }
        nextSync?.cancel()
        nextSync = Task {
            try await Task.sleep(for: TIMES.WAIT_FOR_MORE_CHANGES)
            Task { await sync() }
        }
    }

    func sync() async {
        guard let session else { return }
        guard !isWorking else { return syncSoon() }
        await work {
            defer { receiveWords() }
            try await session.run()
            lastSync = Date()
        }
    }

    func connect(to address: String, email: String, password: String) async {
        await work {
            guard let server = URL(serverAddress: address) else { throw SyncError.wrongAddress }
            let new = try await signIn(server, email, password)
            try store.backUpBeforeSync()
            try new.save(to: file)
            use(new)
        }
        await sync()
    }

    func disconnect() async {
        guard let old = connection else { return }
        stopSyncing()
        connection = nil
        address = SYNC_API.USUAL_ADDRESS
        lastSync = nil
        problem = nil
        try? FileManager.default.removeItem(at: file)
        try? await signOut(old)
    }

    private func use(_ new: SyncConnection) {
        address = new.server.absoluteString
        email = new.email
        connection = new
        session = SyncSession(store: store) { [unowned self] request in
            let reply = try await exchange(new, request)
            if !reply.changes.isEmpty { NotificationCenter.default.post(name: .wordsWillBeReceived, object: self) }
            return reply
        }
    }

    private func stopSyncing() {
        nextSync?.cancel()
        session = nil
    }

    private func work(_ action: () async throws -> Void) async {
        guard !isWorking else { return }
        isWorking = true
        defer { isWorking = false }
        do {
            try await action()
            problem = nil
        } catch {
            problem = error.localizedDescription
            guard error as? SyncError == .signedOut else { return }
            stopSyncing()
            reportSignedOut(error.localizedDescription)
        }
    }
}
