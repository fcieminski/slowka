import Foundation
import Synchronization
import Testing

@testable import SlowkaServer

final class TestMailer: Mailer {
    private let sent = Mutex<[Mail]>([])
    private let failure: UnsentMailError?

    init(failure: UnsentMailError? = nil) { self.failure = failure }

    var mails: [Mail] { sent.withLock { $0 } }

    func send(_ mail: Mail) throws {
        sent.withLock { $0.append(mail) }
        if let failure { throw failure }
    }

    func mails(count: Int) async throws -> [Mail] {
        for _ in 0..<1000 where mails.count < count { try await Task.sleep(for: .milliseconds(10)) }
        #expect(mails.count == count)
        return mails
    }
}

extension Mail {
    var code: String? { text.firstMatch(of: /[A-Z0-9]{5}-[A-Z0-9]{5}/).map { String($0.output) } }
}
