import Foundation

enum Capital {
    case unknown
    case lower
    case upper

    init(_ form: String, at place: Range<String.Index>?, in sentence: String) {
        if form.first?.isUppercase != true {
            self = .lower
        } else if form.count > 1, form == form.uppercased() {
            self = .upper
        } else {
            let before = place.flatMap { sentence[..<$0.lowerBound].last(where: Self.isWordOrSentenceEnd) }
            self = before.map { !Self.SENTENCE_ENDS.contains($0) } == true ? .upper : .unknown
        }
    }

    private static func isWordOrSentenceEnd(_ character: Character) -> Bool {
        character.isLetter || character.isNumber || SENTENCE_ENDS.contains(character)
    }

    static func count(in text: String) -> Int { text.count(where: \.isUppercase) }

    func disagrees(with headword: String) -> Bool {
        let isCapitalized = headword.first?.isUppercase == true
        return switch self {
        case .unknown: false
        case .lower: isCapitalized
        case .upper: !isCapitalized
        }
    }
}
