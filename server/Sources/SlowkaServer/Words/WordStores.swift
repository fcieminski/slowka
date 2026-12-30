import Foundation
import Hummingbird
import Logging
import WordStore

actor WordStores {
    private let folder: URL
    private let logger: Logger
    private var opened: [String: WordStore] = [:]
    private var deleted: Set<String> = []

    init(folder: URL, logger: Logger) {
        self.folder = folder
        self.logger = logger
    }

    func store(of accountID: String) throws -> WordStore {
        if let store = opened[accountID] { return store }
        guard !deleted.contains(accountID) else { throw HTTPError(.unauthorized, message: MESSAGES.SIGNED_OUT) }
        let store = try WordStore(folder: folder(of: accountID))
        opened[accountID] = store
        return store
    }

    func change<Outcome: Sendable>(
        _ accountID: String, _ work: @Sendable (WordStore) throws -> Outcome
    ) throws -> Outcome {
        let store = try store(of: accountID)
        let outcome = try work(store)
        do {
            try store.backUp()
        } catch {
            logger.error("Nie udało się zapisać dziennej kopii słów: \(error)")
        }
        return outcome
    }

    func changeWithinLimit<Outcome: Sendable>(
        _ accountID: String, _ work: @Sendable (WordStore) throws -> Outcome
    ) throws -> Outcome {
        try change(accountID) { store in
            try store.transaction {
                let maxSize = max(try store.sizeInBytes(), WORD_LIMITS.LIST_IN_BYTES)
                let outcome = try work(store)
                guard try store.sizeInBytes() <= maxSize else {
                    throw HTTPError(.contentTooLarge, message: MESSAGES.FULL_LIST)
                }
                return outcome
            }
        }
    }

    func delete(_ accountID: String) throws {
        let folder = folder(of: accountID)
        if FileManager.default.fileExists(atPath: folder.path) { try FileManager.default.removeItem(at: folder) }
        opened[accountID] = nil
        deleted.insert(accountID)
    }

    private func folder(of accountID: String) -> URL { folder.appending(path: accountID) }
}
