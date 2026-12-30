import Hummingbird

struct SessionController: Sendable {
    let accounts: Accounts
    let isEncrypted: Bool

    func addRoutes(to group: RouterGroup<VisitorContext>) {
        group.post("session", use: signIn)
        group.put("password", use: setPassword)
        group.delete("session", use: signOut)
    }

    @Sendable private func signIn(_ request: Request, context: VisitorContext) async throws -> Response {
        let typed = try await request.decode(as: SignInRequest.self, context: context)
        return response(settingCookie: try await accounts.signIn(typed, visitor: Self.visitor(request, context)))
    }

    @Sendable private func setPassword(_ request: Request, context: VisitorContext) async throws -> Response {
        let typed = try await request.decode(as: SetPasswordRequest.self, context: context)
        return response(settingCookie: try await accounts.setPassword(typed, visitor: Self.visitor(request, context)))
    }

    @Sendable private func signOut(_ request: Request, context: VisitorContext) async throws -> Response {
        if let session = context.session { try accounts.store.signOut(sessionID: session.id, accountID: session.accountID) }
        return response(settingCookie: "", lifetime: 0)
    }

    private func response(settingCookie value: String, lifetime: Int = SESSION_COOKIE.LIFETIME_IN_SECONDS) -> Response {
        var response = Response(status: .noContent)
        response.setCookie(
            Cookie(
                name: SESSION_COOKIE.NAME, value: value, maxAge: lifetime, path: SESSION_COOKIE.PATH, secure: isEncrypted,
                httpOnly: true, sameSite: .strict))
        return response
    }

    private static func visitor(_ request: Request, _ context: VisitorContext) -> Visitor {
        let browser = request.headers[.userAgent] ?? ""
        let device = DEVICE_NAMES.BY_USER_AGENT.first { browser.contains($0.0) }?.1
        return Visitor(address: context.address, device: device ?? DEVICE_NAMES.OTHER)
    }
}
