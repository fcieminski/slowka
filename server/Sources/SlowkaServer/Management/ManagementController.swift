import Hummingbird
import NIOPosix

struct ManagementController: Sendable {
    let accounts: AccountStore
    let backup: ServerBackup

    func addRoutes(to group: RouterGroup<ManagementContext>) {
        group.post("code", use: createCode)
        group.post("sign-out", use: signOutEverywhere)
        group.get("backup", use: downloadBackup)
    }

    @Sendable private func createCode(_ request: Request, context: ManagementContext) async throws -> String {
        try accounts.createCodeReturningMessage(for: try await email(in: request, context))
    }

    @Sendable private func signOutEverywhere(_ request: Request, context: ManagementContext) async throws -> String {
        try accounts.signOutReturningMessage(try await email(in: request, context))
    }

    @Sendable private func downloadBackup(_ request: Request, context: ManagementContext) async throws -> Response {
        let archive = try await NIOThreadPool.singleton.runIfActive { try backup.packToFile() }
        return Response(
            status: .ok, headers: [.contentType: MANAGEMENT.ARCHIVE_TYPE], body: try ResponseBody(file: archive))
    }

    private func email(in request: Request, _ context: ManagementContext) async throws -> Email {
        try Email(typed: try await request.decode(as: ManagementRequest.self, context: context).email)
    }
}
