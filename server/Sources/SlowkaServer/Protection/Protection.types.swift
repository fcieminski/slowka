import Foundation

struct AttemptRule: Sendable {
    let maxAttempts: Int
    let windowInSeconds: TimeInterval
    let refusal: String
}
