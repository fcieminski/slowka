import Hummingbird

struct ManagementAccess: RouterMiddleware {
    let keyHash: String

    func handle(
        _ request: Request, context: VisitorContext, next: (Request, VisitorContext) async throws -> Response
    ) async throws -> Response {
        let key = request.headers[.authorization]?.trimmingPrefix(MANAGEMENT.KEY_PREFIX) ?? ""
        guard !key.isEmpty, Secret.hash(String(key)) == keyHash else { throw HTTPError(.forbidden, message: MESSAGES.WRONG_KEY) }
        return try await next(request, context)
    }
}
