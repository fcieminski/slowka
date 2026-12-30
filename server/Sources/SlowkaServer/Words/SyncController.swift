import Foundation
import Hummingbird
import Sync

struct SyncController: Sendable {
    let stores: WordStores
    let serverRun: UUID

    func addRoutes(to group: RouterGroup<SyncContext>) { group.post("sync", use: exchange) }

    @Sendable private func exchange(_ request: Request, context: SyncContext) async throws -> SyncReply {
        let sent = try await request.decode(as: SyncRequest.self, context: context)
        guard !sent.repeatsWord else { throw HTTPError(.badRequest) }
        let asked = sent.cleaned
        if asked.changes.isEmpty { return try await stores.store(of: context.accountID).answer(asked, serverRun: serverRun) }
        return try await stores.changeWithinLimit(context.accountID) { [serverRun] in
            try $0.answer(asked, serverRun: serverRun)
        }
    }
}

extension SyncReply: @retroactive ResponseEncodable {}
