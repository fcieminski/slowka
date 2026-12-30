import Hummingbird

struct CodeController: Sendable {
    let sender: CodeSender

    func addRoutes(to group: RouterGroup<VisitorContext>) { group.post("code", use: send) }

    @Sendable private func send(_ request: Request, context: VisitorContext) async throws -> HTTPResponse.Status {
        try await sender.send(try await request.decode(as: CodeRequest.self, context: context), from: context.address)
        return .noContent
    }
}
