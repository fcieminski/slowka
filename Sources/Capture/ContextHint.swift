import Foundation

struct ContextHint: Sendable {
    let headword: String
    let reading: String
    var before = ""
    var form = ""
    var after = ""

    func fits(_ place: Range<String.Index>, in sentence: String) -> Bool {
        let texts = [(sentence[..<place.lowerBound], before), (sentence[place], form), (sentence[place.upperBound...], after)]
        return texts.allSatisfy { text, pattern in pattern.isEmpty || text.matches(pattern) }
    }
}
