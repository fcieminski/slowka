import Foundation

struct TextPattern: Sendable {
    private let expression: NSRegularExpression

    init(_ pattern: String) { expression = try! NSRegularExpression(pattern: pattern) }

    func matches(_ text: String) -> Bool { match(in: text) != nil }

    func match(in text: String) -> Match? {
        expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)).map { Match(text: text, result: $0) }
    }

    func replaceAll(in text: String, with replacement: String = "") -> String {
        split(text).joined(separator: replacement)
    }

    func split(_ text: String) -> [String] {
        let matches = expression.matches(in: text, range: NSRange(text.startIndex..., in: text))
        guard !matches.isEmpty else { return [text] }
        let separators = matches.map { text.range(of: $0.range) }
        let starts = [text.startIndex] + separators.map(\.upperBound)
        let ends = separators.map(\.lowerBound) + [text.endIndex]
        return zip(starts, ends).map { String(text[$0..<$1]) }
    }

    struct Match {
        fileprivate let text: String
        fileprivate let result: NSTextCheckingResult

        subscript(name: String) -> String? {
            let range = result.range(withName: name)
            return range.location == NSNotFound ? nil : String(text[text.range(of: range)])
        }
    }
}

extension String {
    fileprivate func range(of range: NSRange) -> Range<Index> {
        let start = utf16.index(startIndex, offsetBy: range.location)
        return start..<utf16.index(start, offsetBy: range.length)
    }
}
