import Foundation
import Hummingbird

actor AttemptLimit<Source: Hashable & Sendable> {
    private let rule: AttemptRule
    private(set) var counts: [Source: Int] = [:]
    private var windowEnd = Date.distantPast

    init(_ rule: AttemptRule) { self.rule = rule }

    func start(_ source: Source, now: Date = Date()) throws {
        if now >= windowEnd { openWindow(now) }
        let count = counts[source, default: 0]
        guard count < rule.maxAttempts else { throw HTTPError(.tooManyRequests, message: rule.refusal) }
        counts[source] = count + 1
    }

    private func openWindow(_ now: Date) {
        counts = [:]
        let end = now.addingTimeInterval(rule.windowInSeconds)
        windowEnd = end
        Task {
            try? await Task.sleep(for: .seconds(rule.windowInSeconds))
            if windowEnd == end { counts = [:] }
        }
    }

    func takeBack(_ source: Source) { counts[source]? -= 1 }

    func forget(_ source: Source) { counts[source] = nil }
}
