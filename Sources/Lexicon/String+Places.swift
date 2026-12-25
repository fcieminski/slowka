import Foundation

extension String {
    public func places(of text: String) -> [Range<Index>] {
        guard !text.isEmpty else { return [] }
        var found: [Range<Index>] = []
        while let next = range(of: text, options: .caseInsensitive, range: (found.last?.upperBound ?? startIndex)..<endIndex) {
            found.append(next)
        }
        return found
    }

    func wholeWord(_ word: String, from start: Index?) -> Range<Index>? {
        let places = places(of: word).filter {
            self[..<$0.lowerBound].last?.isLetter != true && self[$0.upperBound...].first?.isLetter != true
        }
        return places.first { $0.lowerBound >= start ?? startIndex } ?? places.first
    }
}
