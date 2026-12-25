import SwiftUI
import WordModel

enum SentenceHighlight {
    static func text(_ word: Word, places: [Range<String.Index>]) -> AttributedString {
        var text = AttributedString(word.sentence)
        for place in places {
            guard let range = Range(place, in: text) else { continue }
            text[range].foregroundColor = COLORS.ACCENT
            text[range].inlinePresentationIntent = .stronglyEmphasized
        }
        return text
    }
}
