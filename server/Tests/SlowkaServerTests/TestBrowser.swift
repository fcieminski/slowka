import Foundation
import HTTPTypes
import Hummingbird
import HummingbirdTesting

@testable import SlowkaServer

struct TestBrowser {
    static let REAL_ADDRESS = HTTPField.Name("X-Real-IP")!
    static let FORWARDED_ADDRESS = HTTPField.Name("X-Forwarded-For")!

    let client: any TestClientProtocol
    var cookie: String?
    var origin: String? = "http://localhost"
    var userAgent: String?
    var address: String?
    var forwardedAddress: String?
    var authorization: String?

    func from(_ address: String) -> TestBrowser {
        var browser = self
        browser.address = address
        return browser
    }

    func with(token: String) -> TestBrowser {
        var browser = self
        browser.cookie = "\(SESSION_COOKIE.NAME)=\(token)"
        return browser
    }

    func with(_ reply: TestResponse) -> TestBrowser {
        var browser = self
        browser.cookie = reply.headers[.setCookie]?.split(separator: ";").first.map(String.init)
        return browser
    }

    func send(_ method: HTTPRequest.Method, _ path: String) async throws -> TestResponse {
        try await client.execute(uri: path, method: method, headers: headers)
    }

    func send(_ method: HTTPRequest.Method, _ path: String, _ body: some Encodable) async throws -> TestResponse {
        try await client.execute(
            uri: path, method: method, headers: headers, body: ByteBuffer(bytes: try JSONEncoder().encode(body)))
    }

    func sendForm(_ path: String, _ form: String) async throws -> TestResponse {
        try await client.execute(uri: path, method: .post, headers: headers, body: ByteBuffer(string: form))
    }

    private var headers: HTTPFields {
        var headers: HTTPFields = [:]
        headers[.origin] = origin
        headers[.cookie] = cookie
        headers[.userAgent] = userAgent
        headers[Self.REAL_ADDRESS] = address
        headers[Self.FORWARDED_ADDRESS] = forwardedAddress
        headers[.authorization] = authorization
        return headers
    }
}

extension TestResponse {
    func json<Value: Decodable>(_ type: Value.Type = Value.self) throws -> Value {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(type, from: Data(body.readableBytesView))
    }
}
