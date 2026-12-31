import Foundation
import Hummingbird
import WordModel

struct AccountController: Sendable {
    let accounts: Accounts
    let stores: WordStores
    let dictionaries: ChosenDictionaries

    func addRoutes(to group: RouterGroup<AccountContext>) {
        group.get("account", use: show)
        group.put("account/password", use: changePassword)
        group.put("account/languages/:language", use: addDictionary)
        group.delete("account/languages/:language", use: removeDictionary)
        group.delete("account/devices/:id", use: signOutDevice)
        group.post("account/deletion", use: delete)
        group.get("account/words.csv", use: downloadWords)
    }

    @Sendable private func show(_ request: Request, context: AccountContext) async throws -> AccountCard {
        let account = try accounts.account(of: context.session)
        return AccountCard(
            email: account.email.text, devices: try accounts.store.devices(of: context.session),
            languages: try dictionaries.languages(of: account.id), dictionaries: dictionaries.available.sorted())
    }

    @Sendable private func addDictionary(_ request: Request, context: AccountContext) async throws -> HTTPResponse.Status {
        try dictionaries.add(context.parameters.require("language"), to: context.accountID)
        return .noContent
    }

    @Sendable private func removeDictionary(_ request: Request, context: AccountContext) async throws -> HTTPResponse.Status {
        try dictionaries.remove(context.parameters.require("language"), from: context.accountID)
        return .noContent
    }

    @Sendable private func changePassword(_ request: Request, context: AccountContext) async throws -> HTTPResponse.Status {
        let typed = try await request.decode(as: ChangePasswordRequest.self, context: context)
        try await accounts.changePassword(typed, session: context.session, address: context.address)
        return .noContent
    }

    @Sendable private func signOutDevice(_ request: Request, context: AccountContext) async throws -> HTTPResponse.Status {
        try accounts.store.signOut(sessionID: try context.parameters.require("id"), accountID: context.accountID)
        return .noContent
    }

    @Sendable private func delete(_ request: Request, context: AccountContext) async throws -> HTTPResponse.Status {
        let typed = try await request.decode(as: DeleteAccountRequest.self, context: context)
        let account = try await accounts.owner(
            of: context.session, password: typed.password, address: context.address)
        try await stores.delete(account.id)
        try accounts.store.delete(account)
        return .noContent
    }

    @Sendable private func downloadWords(_ request: Request, context: AccountContext) async throws -> Response {
        let words = try await stores.store(of: context.accountID).words()
        return Response(
            status: .ok, headers: [.contentType: WORDS_FILE.TYPE, .contentDisposition: WORDS_FILE.ATTACHMENT],
            body: ResponseBody(byteBuffer: ByteBuffer(string: WordsFile.text(words))))
    }
}
