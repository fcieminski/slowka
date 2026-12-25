import Foundation

extension StringProtocol {
    func matches(_ pattern: String) -> Bool { range(of: pattern, options: .regularExpression) != nil }
}

extension String {
    func place(of text: String, from start: Index?) -> Range<Index>? {
        start.flatMap { range(of: text, range: $0..<endIndex) } ?? range(of: text)
    }
}
