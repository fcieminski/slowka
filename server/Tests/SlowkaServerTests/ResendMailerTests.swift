import Foundation
import HTTPTypes
import Hummingbird
import HummingbirdTesting
import Synchronization
import Testing

@testable import SlowkaServer

@Suite struct ResendMailerTests {
    let mail = Mail(from: "Kotobako <a@example.com>", to: "b@example.com", replyTo: "c@example.com", subject: "Kod", text: "żółw")

    private func send(answering status: HTTPResponse.Status) async throws -> (Request, [String: String])? {
        let received = Mutex<(Request, [String: String])?>(nil)
        let router = Router()
        router.post("emails") { request, context in
            let body = try await request.decode(as: [String: String].self, context: context)
            received.withLock { $0 = (request, body) }
            return Response(status: status, body: ResponseBody(byteBuffer: ByteBuffer(string: "daily_quota_exceeded")))
        }
        try await Application(router: router).test(.live) { [mail] client in
            let port = try #require(client.port)
            let address = try #require(URL(string: "http://localhost:\(port)/emails"))
            try await ResendMailer(key: "secret", address: address).send(mail)
        }
        return received.withLock { $0 }
    }

    @Test func mailIsSentInFormatOfResend() async throws {
        let (request, body) = try #require(try await send(answering: .ok))
        #expect(request.headers[.authorization] == "Bearer secret" && request.headers[.contentType] == "application/json")
        #expect(
            body == [
                "from": mail.from, "to": mail.to, "reply_to": mail.replyTo, "subject": mail.subject, "text": mail.text,
            ])
    }

    @Test func refusalSaysWhy() async throws {
        let error = await #expect(throws: UnsentMailError.self) { try await send(answering: .tooManyRequests) }
        #expect(error?.details == "429 daily_quota_exceeded")
    }

    @Test func noConnectionIsReported() async throws {
        let address = try #require(URL(string: "http://127.0.0.1:1/emails"))
        await #expect(throws: UnsentMailError.self) { try await ResendMailer(key: "secret", address: address).send(mail) }
    }
}
