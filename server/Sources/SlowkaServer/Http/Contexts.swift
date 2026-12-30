import Foundation
import Hummingbird
import Sync

struct VisitorContext: RequestContext {
    var coreContext: CoreRequestContextStorage
    var session: Session?
    var address: ClientAddress

    var maxUploadSize: Int { REQUEST_LIMITS.MAX_VISITOR_BODY_IN_BYTES }

    init(source: Source) {
        coreContext = .init(source: source)
        address = ClientAddress(source.channel.remoteAddress)
    }
}

struct AccountContext: ChildRequestContext {
    var coreContext: CoreRequestContextStorage
    let session: Session
    let address: ClientAddress

    var accountID: String { session.accountID }
    var maxUploadSize: Int { REQUEST_LIMITS.MAX_BODY_IN_BYTES }

    init(context: VisitorContext) throws {
        guard let session = context.session else { throw HTTPError(.unauthorized, message: MESSAGES.SIGNED_OUT) }
        coreContext = context.coreContext
        self.session = session
        address = context.address
    }
}

struct SyncContext: ChildRequestContext {
    var coreContext: CoreRequestContextStorage
    let accountID: String

    var maxUploadSize: Int { REQUEST_LIMITS.MAX_SYNC_BODY_IN_BYTES }
    var requestDecoder: JSONDecoder { SyncJSON.decoder }
    var responseEncoder: JSONEncoder { SyncJSON.encoder }

    init(context: AccountContext) {
        coreContext = context.coreContext
        accountID = context.accountID
    }
}
