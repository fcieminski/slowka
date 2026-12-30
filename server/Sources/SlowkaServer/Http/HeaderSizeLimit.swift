import Hummingbird

struct HeaderSizeLimit: RouterMiddleware {
    func handle(
        _ request: Request, context: VisitorContext, next: (Request, VisitorContext) async throws -> Response
    ) async throws -> Response {
        let texts = [request.uri.string, request.head.authority ?? ""] + request.headers.flatMap { [$0.name.rawName, $0.value] }
        guard texts.map(\.utf8.count).reduce(0, +) <= REQUEST_LIMITS.MAX_HEADERS_IN_BYTES else {
            throw HTTPError(.requestHeaderFieldsTooLarge)
        }
        return try await next(request, context)
    }
}
