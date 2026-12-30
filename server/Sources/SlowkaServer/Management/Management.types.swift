import Foundation
import Hummingbird

struct ManagementContext: ChildRequestContext {
    var coreContext: CoreRequestContextStorage

    var requestDecoder: URLEncodedFormDecoder { URLEncodedFormDecoder() }

    init(context: VisitorContext) { coreContext = context.coreContext }
}

struct ManagementRequest: Decodable {
    let email: String
}

struct UnknownAccountError: LocalizedError {
    let email: Email

    var errorDescription: String? { "Nie ma konta „\(email.text)”." }
}
