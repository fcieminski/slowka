import Foundation
import WordStore

extension WordStore {
    public func answer(_ request: SyncRequest, serverRun: UUID) throws -> SyncReply {
        try merge(request.changes)
        let revision = try revision()
        let received = Set(request.changes)
        let after = request.serverRun == serverRun ? request.after : 0
        let news = try changes(after: after).filter { !received.contains($0) }
        return SyncReply(serverRun: serverRun, revision: revision, changes: news)
    }
}
