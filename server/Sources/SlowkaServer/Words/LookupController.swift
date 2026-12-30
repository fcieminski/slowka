import Hummingbird

struct LookupController: Sendable {
    let lookup: WordLookup

    func addRoutes(to group: RouterGroup<AccountContext>) {
        group.post("lookup", use: lookUpText)
        group.post("lookup/word", use: lookUpWord)
        group.post("lookup/card", use: showCard)
    }

    @Sendable private func lookUpText(_ request: Request, context: AccountContext) async throws -> LookupReply {
        try lookup.look(up: try await request.decode(as: TextRequest.self, context: context).text)
    }

    @Sendable private func lookUpWord(_ request: Request, context: AccountContext) async throws -> WordCard {
        try lookup.card(at: try await request.decode(as: PlaceRequest.self, context: context))
    }

    @Sendable private func showCard(_ request: Request, context: AccountContext) async throws -> WordCard {
        lookup.card(of: try await request.decode(as: WordChanges.self, context: context).newWord())
    }
}
