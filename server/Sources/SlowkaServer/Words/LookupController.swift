import Hummingbird

struct LookupController: Sendable {
    let lookups: WordLookups

    func addRoutes(to group: RouterGroup<AccountContext>) {
        group.post("lookup", use: lookUpText)
        group.post("lookup/word", use: lookUpWord)
        group.post("lookup/card", use: showCard)
    }

    @Sendable private func lookUpText(_ request: Request, context: AccountContext) async throws -> LookupReply {
        let text = try await request.decode(as: TextRequest.self, context: context).text
        return try lookups.lookup(for: context.accountID).look(up: text)
    }

    @Sendable private func lookUpWord(_ request: Request, context: AccountContext) async throws -> WordCard {
        let place = try await request.decode(as: PlaceRequest.self, context: context)
        return try lookups.lookup(for: context.accountID).card(at: place)
    }

    @Sendable private func showCard(_ request: Request, context: AccountContext) async throws -> WordCard {
        let word = try await request.decode(as: WordChanges.self, context: context).newWord()
        return try lookups.lookup(for: context.accountID).card(of: word)
    }
}
