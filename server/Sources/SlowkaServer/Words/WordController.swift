import Foundation
import Hummingbird
import WordModel
import WordStore

struct WordController: Sendable {
    let stores: WordStores
    let lookups: WordLookups

    func addRoutes(to group: RouterGroup<AccountContext>) {
        group.get("words", use: list)
        group.post("words", use: add)
        group.get("words/:id", use: show)
        group.patch("words/:id", use: change)
        group.put("words/:id/learned", use: setLearned)
        group.delete("words/:id", use: delete)
    }

    @Sendable private func list(_ request: Request, context: AccountContext) async throws -> [Word] {
        try await stores.store(of: context.accountID).words()
    }

    @Sendable private func add(_ request: Request, context: AccountContext) async throws -> AddReply {
        let word = try await request.decode(as: WordChanges.self, context: context).newWord()
        return AddReply(try await stores.changeWithinLimit(context.accountID) { try $0.add(word) })
    }

    @Sendable private func show(_ request: Request, context: AccountContext) async throws -> WordCard {
        let id = try Self.wordID(context)
        return try lookups.lookup(for: context.accountID).card(of: try await stores.store(of: context.accountID).word(id))
    }

    @Sendable private func change(_ request: Request, context: AccountContext) async throws -> WordCard {
        let id = try Self.wordID(context)
        let changes = try await request.decode(as: WordChanges.self, context: context)
        let saved = try await stores.changeWithinLimit(context.accountID) { store in
            let word = try store.word(id)
            let changed = try changes.applied(to: word)
            return changed == word ? word : try store.update(changed)
        }
        return try lookups.lookup(for: context.accountID).card(of: saved)
    }

    @Sendable private func setLearned(_ request: Request, context: AccountContext) async throws -> HTTPResponse.Status {
        let id = try Self.wordID(context)
        let isLearned = try await request.decode(as: LearnedRequest.self, context: context).isLearned
        try await stores.change(context.accountID) { try $0.setLearned(isLearned, for: [$0.word(id)]) }
        return .noContent
    }

    @Sendable private func delete(_ request: Request, context: AccountContext) async throws -> HTTPResponse.Status {
        let id = try Self.wordID(context)
        try await stores.change(context.accountID) { try $0.delete([$0.word(id)]) }
        return .noContent
    }

    private static func wordID(_ context: AccountContext) throws -> UUID { try context.parameters.require("id", as: UUID.self) }
}

extension WordStore {
    fileprivate func word(_ id: UUID) throws -> Word {
        guard let word = try words().first(where: { $0.id == id }) else {
            throw HTTPError(.notFound, message: MESSAGES.NO_WORD)
        }
        return word
    }
}

extension AddReply {
    fileprivate init(_ result: AddResult) {
        switch result {
        case .added(let word): self.init(word: word, isNew: true, gainedSentence: false)
        case .existing(let word, let gainedSentence): self.init(word: word, isNew: false, gainedSentence: gainedSentence)
        }
    }
}
