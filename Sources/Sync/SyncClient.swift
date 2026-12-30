import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

public struct SyncClient: Sendable {
    let connection: SyncConnection

    public init(connection: SyncConnection) { self.connection = connection }

    public static func signIn(to server: URL, email: String, password: String) async throws -> SyncConnection {
        let body = try JSONEncoder().encode(SignIn(email: email, password: password))
        let (_, response) = try await send(HTTP.POST, SYNC_API.SESSION_PATH, to: server, body: body)
        let headers = response.allHeaderFields as? [String: String] ?? [:]
        let cookies = HTTPCookie.cookies(withResponseHeaderFields: headers, for: server)
        guard let token = cookies.first(where: { $0.name == SYNC_API.SESSION_COOKIE })?.value else { throw SyncError.notSlowka }
        return SyncConnection(server: server, email: email, token: token)
    }

    public func signOut() async throws {
        _ = try await Self.send(HTTP.DELETE, SYNC_API.SESSION_PATH, to: connection.server, token: connection.token)
    }

    public func exchange(_ request: SyncRequest) async throws -> SyncReply {
        let (data, _) = try await Self.send(
            HTTP.POST, SYNC_API.CHANGES_PATH, to: connection.server, token: connection.token,
            body: SyncJSON.encoder.encode(request))
        guard let reply = try? SyncJSON.decoder.decode(SyncReply.self, from: data) else { throw SyncError.notSlowka }
        return reply
    }

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.timeoutIntervalForRequest = TIMEOUT_IN_SECONDS
        return URLSession(configuration: configuration)
    }()

    private static func send(
        _ method: String, _ path: String, to server: URL, token: String? = nil, body: Data? = nil
    ) async throws -> (Data, HTTPURLResponse) {
        var request = URLRequest(url: server.appending(path: path))
        request.httpMethod = method
        request.httpBody = body
        request.setValue(HTTP.JSON, forHTTPHeaderField: "Content-Type")
        request.setValue(SYNC_API.MAC_APP, forHTTPHeaderField: "User-Agent")
        request.setValue(server.absoluteString, forHTTPHeaderField: "Origin")
        if let token { request.setValue("\(SYNC_API.SESSION_COOKIE)=\(token)", forHTTPHeaderField: "Cookie") }
        let (data, response) = try await answer(to: request)
        guard !HTTP.SUCCESS.contains(response.statusCode) else { return (data, response) }
        if response.statusCode == HTTP.UNAUTHORIZED, token != nil { throw SyncError.signedOut }
        guard response.statusCode != HTTP.BAD_REQUEST, let refusal = try? JSONDecoder().decode(Refusal.self, from: data)
        else { throw SyncError.notSlowka }
        throw SyncError.refused(refusal.error.message)
    }

    private static func answer(to request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        do {
            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse else { throw SyncError.notSlowka }
            return (data, response)
        } catch let error as URLError {
            throw error.code == .appTransportSecurityRequiresSecureConnection ? SyncError.unencrypted : SyncError.unreachable
        }
    }
}
