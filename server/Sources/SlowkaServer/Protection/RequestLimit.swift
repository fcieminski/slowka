import Foundation
import Hummingbird

struct RequestLimit: RouterMiddleware {
    let isBehindProxy: Bool
    private let limit = AttemptLimit<ClientAddress>(ATTEMPT_RULES.REQUESTS_FROM_ADDRESS)

    init(isBehindProxy: Bool) { self.isBehindProxy = isBehindProxy }

    func handle(
        _ request: Request, context: VisitorContext, next: (Request, VisitorContext) async throws -> Response
    ) async throws -> Response {
        var context = context
        if isBehindProxy, let address = request.headers[PROXY.CLIENT_ADDRESS] {
            context.address = ClientAddress(text: address) ?? context.address
        }
        try await limit.start(context.address)
        return try await next(request, context)
    }
}
