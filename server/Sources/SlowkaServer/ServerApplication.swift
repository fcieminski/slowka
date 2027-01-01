import Foundation
import Hummingbird
import HummingbirdCore
import Language
import Lexicon
import Logging
import NIOCore
import Synchronization
import WordModel

public struct ServerApplication: Sendable {
    let accounts: Accounts
    let stores: WordStores
    let lexicon: Lexicon
    private let dataFolder: URL
    private let website: Website?
    private let codeSender: CodeSender?
    private let serverRun = UUID()
    private let logger: Logger

    public init(dataFolder: URL, dictionaries: URL, website: Website?) throws {
        let lexicon = try Lexicon(folder: dictionaries)
        try self.init(dataFolder: dataFolder, lexicon: lexicon, website: website, hasher: PasswordHasher()) {
            ResendMailer(key: $0.key)
        }
    }

    init(
        dataFolder: URL, lexicon: Lexicon, website: Website?, hasher: PasswordHasher,
        mailer: (MailSettings) -> any Mailer
    ) throws {
        try JapaneseTokenizer.check()
        let store = try AccountStore(folder: dataFolder)
        accounts = Accounts(store: store, hasher: hasher)
        self.dataFolder = dataFolder
        self.website = website
        self.lexicon = lexicon
        var logger = Logger(label: Self.NAME)
        logger.logLevel = .warning
        self.logger = logger
        codeSender = website.flatMap { [logger] website in
            website.mail.map { CodeSender(store: store, website: website, settings: $0, mailer: mailer($0), logger: logger) }
        }
        stores = WordStores(folder: dataFolder.appending(path: Self.WORDS_FOLDER), logger: logger)
    }

    public func run(host: String, port: Int, onStart: @escaping @Sendable ([String]) -> Void) async throws {
        guard !host.isEmpty else { throw UnknownHostError(host: host) }
        do {
            let hosts = hosts(for: host)
            let startsLeft = Mutex(hosts.count)
            let servers = hosts.map { host in
                application(host: host, port: port) {
                    let isLast = startsLeft.withLock { left in
                        left -= 1
                        return left == 0
                    }
                    if isLast { onStart(hosts) }
                }
            }
            var main = servers[0]
            for other in servers.dropFirst() { main.addServices(other) }
            let service = main
            try await withThrowingTaskGroup(of: Void.self) { group in
                group.addTask { try await cleanRegularly() }
                try await service.runService()
                group.cancelAll()
            }
        } catch let error as IOError where error.errnoCode == EADDRINUSE {
            throw PortTakenError(port: port)
        } catch let error as IOError where error.errnoCode == EADDRNOTAVAIL {
            throw UnknownHostError(host: host)
        }
    }

    private func cleanRegularly() async throws {
        while !Task.isCancelled {
            do {
                try accounts.store.deleteExpired()
            } catch {
                logger.error("Nie udało się usunąć wygasłych kodów i sesji: \(error)")
            }
            try await Task.sleep(for: AccountStore.TIME_BETWEEN_CLEANINGS)
        }
    }

    func hosts(for host: String) -> [String] {
        website != nil || host == SERVER_DEFAULTS.EVERY_ADDRESS ? [host] : [SERVER_DEFAULTS.HOST, host].unique { $0 }
    }

    func application(
        host: String = SERVER_DEFAULTS.HOST, port: Int = SERVER_DEFAULTS.PORT,
        onStart: @escaping @Sendable () -> Void = {}
    ) -> Application<RouterResponder<VisitorContext>> {
        Application(
            router: router(),
            server: .http1(configuration: .init(idleTimeout: CONNECTION_LIMITS.IDLE_TIMEOUT)),
            configuration: ApplicationConfiguration(
                address: .hostname(host, port: port), serverName: Self.NAME,
                availableConnectionsDelegate: MaximumAvailableConnections(CONNECTION_LIMITS.MAX_OPEN)),
            onServerRunning: { _ in onStart() },
            logger: logger)
    }

    private func router() -> Router<VisitorContext> {
        let router = Router(context: VisitorContext.self)
        router.addMiddleware {
            HeaderSizeLimit()
            ContentSecurityMiddleware(contentSecurityPolicy: CONTENT_SECURITY_POLICY)
            FileMiddleware(websiteFolder, cacheControl: Self.CACHE_CONTROL, searchForIndexHtml: true, logger: logger)
        }
        let visitors = router.group("api").add(middleware: ErrorTranslator())
            .add(middleware: RequestLimit(isBehindProxy: website != nil)).add(middleware: OriginCheck())
            .add(middleware: SessionReader(store: accounts.store))
        SiteController(website: website).addRoutes(to: visitors)
        SessionController(accounts: accounts, isEncrypted: website != nil).addRoutes(to: visitors)
        if let codeSender { CodeController(sender: codeSender).addRoutes(to: visitors) }
        if let keyHash = website?.managementKeyHash {
            let managers = visitors.group("management").add(middleware: ManagementAccess(keyHash: keyHash))
            ManagementController(accounts: accounts.store, backup: ServerBackup(of: dataFolder))
                .addRoutes(to: managers.group(context: ManagementContext.self))
        }
        let sources = lexicon.sources
        visitors.get("sources") { _, _ in sources }

        let dictionaries = ChosenDictionaries(store: accounts.store, available: lexicon.languages)
        let lookups = WordLookups(lexicon: lexicon, dictionaries: dictionaries)
        let members = visitors.group(context: AccountContext.self)
        AccountController(accounts: accounts, stores: stores, dictionaries: dictionaries).addRoutes(to: members)
        LookupController(lookups: lookups).addRoutes(to: members)
        WordController(stores: stores, lookups: lookups).addRoutes(to: members)
        CaptureController(stores: stores, lookups: lookups).addRoutes(to: members)
        SyncController(stores: stores, serverRun: serverRun).addRoutes(to: members.group(context: SyncContext.self))
        return router
    }

    private var websiteFolder: String { Bundle.module.resourceURL!.appending(path: Self.WEBSITE_FOLDER).path }
}
