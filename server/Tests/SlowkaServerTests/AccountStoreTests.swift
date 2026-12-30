import Foundation
import Testing
import WordModel

@testable import SlowkaServer

@Suite struct AccountStoreTests {
    let folder = TestFolder()
    let store: AccountStore
    let hasher = PasswordHasher(rounds: 2)
    let email = Email(TEST_ACCOUNT.EMAIL)!
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    init() throws { store = try AccountStore(folder: folder.url) }

    private func account(_ email: Email? = nil, password: String = TEST_ACCOUNT.PASSWORD) async throws -> Account {
        let email = email ?? self.email
        let code = try store.createCode(for: email, now: now).text
        return try #require(try store.setPassword(await hasher.hash(password), for: email, code: code, now: now))
    }

    private func token(_ account: Account, device: String = TEST_ACCOUNT.DEVICE, now: Date? = nil) throws -> String {
        try #require(try store.addSession(for: account, device: device, now: now ?? self.now))
    }

    private func session(_ token: String, now: Date? = nil) throws -> Session? {
        try store.session(token: token, now: now ?? self.now)
    }

    private func savedBytes() throws -> Data {
        let files = try FileManager.default.contentsOfDirectory(at: folder.url, includingPropertiesForKeys: nil)
        return try files.map { try Data(contentsOf: $0) }.reduce(Data(), +)
    }

    @Test func codeWorksOnlyOnce() async throws {
        let code = try store.createCode(for: email, now: now)
        let password = try await hasher.hash(TEST_ACCOUNT.PASSWORD)
        #expect(code.isNewAccount)
        #expect(try store.setPassword(password, for: email, code: code.text, now: now) != nil)
        #expect(try store.setPassword(password, for: email, code: code.text, now: now) == nil)
        #expect(try !store.createCode(for: email, now: now).isNewAccount)
    }

    @Test func codeCanBeTypedInLowercaseWithoutDash() throws {
        let code = try store.createCode(for: email, now: now).text
        #expect(try store.accepts(code: " " + code.lowercased().replacing("-", with: " "), for: email, now: now))
    }

    @Test func codeExpiresAndIsReplacedByNewOne() throws {
        let first = try store.createCode(for: email, now: now)
        #expect(try !store.accepts(code: first.text, for: email, now: first.expiresAt))
        let second = try store.createCode(for: email, now: now)
        #expect(try !store.accepts(code: first.text, for: email, now: now))
        #expect(try store.accepts(code: second.text, for: email, now: now))
    }

    @Test func unusedCodeAndForgottenDeviceDisappear() async throws {
        _ = try token(try await account())
        let expiry = try store.createCode(for: #require(Email(TEST_ACCOUNT.OTHER_EMAIL)), now: now).expiresAt
        let database = try Database(path: folder.url.appending(path: AccountStore.FILES.DATABASE).path)
        let count = { (table: String) in try database.query("SELECT count(*) FROM \(table)") { $0.integer(0) }[0] }
        try store.deleteExpired(now: expiry.addingTimeInterval(-1))
        #expect(try count("entry_code") == 1 && count("session") == 1)
        try store.deleteExpired(now: expiry)
        #expect(try count("entry_code") == 0 && count("session") == 1)
        #expect(try savedBytes().range(of: Data(TEST_ACCOUNT.OTHER_EMAIL.utf8)) == nil)
        try store.deleteExpired(now: now.addingTimeInterval(AccountStore.LIFETIMES.UNUSED_SESSION_IN_SECONDS))
        #expect(try count("session") == 0)
    }

    @Test(arguments: ["", "-", "ABCDE-FGHJK", "%"]) func wrongCodeIsRejected(_ typed: String) throws {
        _ = try store.createCode(for: email, now: now)
        #expect(try !store.accepts(code: typed, for: email, now: now))
    }

    @Test func codeWorksOnlyForItsAddress() throws {
        let code = try store.createCode(for: email, now: now).text
        #expect(try !store.accepts(code: code, for: #require(Email(TEST_ACCOUNT.OTHER_EMAIL)), now: now))
    }

    @Test func newPasswordKeepsAccountAndSignsOutEveryDevice() async throws {
        let first = try await account()
        let token = try token(first)
        let second = try await account(password: TEST_ACCOUNT.NEW_PASSWORD)
        #expect(first.id == second.id && first.password != second.password)
        #expect(try session(token) == nil)
    }

    @Test func oldPasswordCheckedJustBeforeChangeGivesNoSession() async throws {
        let old = try await account()
        _ = try await account(password: TEST_ACCOUNT.NEW_PASSWORD)
        #expect(try store.addSession(for: old, device: TEST_ACCOUNT.DEVICE, now: now) == nil)
    }

    @Test func changedPasswordKeepsOnlyThisDevice() async throws {
        let account = try await account()
        let (mine, other) = (try token(account), try token(account))
        let session = try #require(try session(mine))
        let unused = try store.createCode(for: email, now: now).text
        let password = try await hasher.hash(TEST_ACCOUNT.NEW_PASSWORD)
        try store.changePassword(password, keeping: session)
        #expect(try !store.accepts(code: unused, for: email, now: now))
        #expect(try store.account(email: email)?.password == password)
        #expect(try self.session(mine) == session && self.session(other) == nil)
    }

    @Test func signedOutDeviceCannotChangePassword() async throws {
        let account = try await account()
        let session = try #require(try session(try token(account)))
        try store.signOut(sessionID: session.id, accountID: account.id)
        try store.changePassword(await hasher.hash(TEST_ACCOUNT.NEW_PASSWORD), keeping: session)
        #expect(try store.account(email: email) == account)
    }

    @Test func usedSessionLastsAndUnusedEnds() async throws {
        let token = try token(try await account())
        let almost = AccountStore.LIFETIMES.UNUSED_SESSION_IN_SECONDS - 1
        let later = now.addingTimeInterval(almost)
        #expect(try session(token, now: later) != nil)
        #expect(try session(token, now: later.addingTimeInterval(almost)) != nil)
        #expect(try session(token, now: later.addingTimeInterval(2 * almost + 2)) == nil)
    }

    @Test func devicesAreListedFromLastUsed() async throws {
        let account = try await account()
        let older = try token(account, device: "iPhone")
        let newer = try token(account, device: "Android", now: now.addingTimeInterval(60))
        let session = try #require(try session(older))
        let devices = try store.devices(of: session, now: now)
        #expect(devices.map(\.name) == ["Android", "iPhone"] && devices.map(\.isCurrent) == [false, true])
        try store.signOut(sessionID: devices[0].id, accountID: account.id)
        #expect(try self.session(newer) == nil && self.session(older) == session)
    }

    @Test func deviceUnusedForTooLongIsNotListed() async throws {
        let account = try await account()
        _ = try token(account, device: "iPhone")
        let used = now.addingTimeInterval(AccountStore.LIFETIMES.UNUSED_SESSION_IN_SECONDS / 2)
        let session = try #require(try session(try token(account, device: "Android", now: used), now: used))
        let later = now.addingTimeInterval(AccountStore.LIFETIMES.UNUSED_SESSION_IN_SECONDS)
        #expect(try store.devices(of: session, now: later).map(\.name) == ["Android"])
    }

    @Test func deviceOfOtherPersonCannotBeSignedOut() async throws {
        let token = try token(try await account())
        let other = try await account(Email(TEST_ACCOUNT.OTHER_EMAIL))
        let session = try #require(try session(token))
        try store.signOut(sessionID: session.id, accountID: other.id)
        #expect(try self.session(token) == session)
    }

    @Test func personCanBeSignedOutEverywhere() async throws {
        let mine = try token(try await account())
        let other = try token(try await account(Email(TEST_ACCOUNT.OTHER_EMAIL)))
        let unused = try store.createCode(for: email, now: now).text
        #expect(try store.signOutEverywhere(email))
        #expect(try session(mine) == nil && session(other) != nil)
        #expect(try !store.accepts(code: unused, for: email, now: now))
        #expect(try !store.signOutEverywhere(#require(Email("ela@example.com"))))
    }

    @Test func deletedAccountLeavesNothing() async throws {
        let account = try await account()
        let token = try token(account)
        let unused = try store.createCode(for: email, now: now).text
        try store.delete(account)
        #expect(try store.account(email: email) == nil && session(token) == nil)
        #expect(try !store.accepts(code: unused, for: email, now: now))
        #expect(try savedBytes().range(of: Data(email.text.utf8)) == nil)
        #expect(try store.createCode(for: email, now: now).isNewAccount)
    }

    @Test func fileHoldsNoSecrets() async throws {
        let token = try token(try await account())
        let code = try store.createCode(for: email, now: now).text
        let content = try savedBytes()
        for secret in [TEST_ACCOUNT.PASSWORD, token, code, code.replacing("-", with: "")] {
            #expect(content.range(of: Data(secret.utf8)) == nil)
        }
        #expect(content.range(of: Data(Secret.hash(token).utf8)) != nil)
    }

    @Test func fullDiskDoesNotEndSession() async throws {
        let token = try token(await account())
        try Database(path: folder.url.appending(path: "accounts.sqlite").path).execute(
            "CREATE TRIGGER full_disk BEFORE UPDATE ON session BEGIN SELECT RAISE(FAIL, 'database or disk is full'); END")
        #expect(try session(token, now: now.addingTimeInterval(2 * 60 * 60)) != nil)
    }

    @Test func unavailableFileIsExplained() throws {
        let blocked = TestFolder()
        try FileManager.default.createDirectory(
            at: blocked.url.appending(path: "accounts.sqlite"), withIntermediateDirectories: true)
        let error = #expect(throws: UnavailableAccountsError.self) { try AccountStore(folder: blocked.url) }
        #expect(error?.errorDescription?.contains("wolne miejsce") == true)
        #expect(error?.errorDescription?.contains(blocked.url.path) == true)
    }
}
