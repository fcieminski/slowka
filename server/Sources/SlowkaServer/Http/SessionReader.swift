import Hummingbird

struct SessionReader: RouterMiddleware {
    let store: AccountStore

    func handle(
        _ request: Request, context: VisitorContext, next: (Request, VisitorContext) async throws -> Response
    ) async throws -> Response {
        var context = context
        context.session = try request.cookies[SESSION_COOKIE.NAME].flatMap { try store.session(token: $0.value) }
        return try await next(request, context)
    }
}
