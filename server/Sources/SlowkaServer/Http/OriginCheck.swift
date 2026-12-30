import HTTPTypes
import Hummingbird

struct OriginCheck: RouterMiddleware {
    func handle(
        _ request: Request, context: VisitorContext, next: (Request, VisitorContext) async throws -> Response
    ) async throws -> Response {
        guard request.method == .get || isFromThisSite(request) else {
            throw HTTPError(.forbidden, message: MESSAGES.OTHER_SITE)
        }
        return try await next(request, context)
    }

    private func isFromThisSite(_ request: Request) -> Bool {
        guard let origin = request.headers[.origin], let host = request.head.authority else { return false }
        return ORIGIN_SCHEMES.contains { origin == $0 + host }
    }
}
