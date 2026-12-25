struct MarkedSentence {
    let sentence: String
    let places: [Range<String.Index>]

    var highlighted: String { replacingPlaces(with: \.html) }
    var withGap: String { places.isEmpty ? "" : replacingPlaces { _ in Self.GAP } }

    private func replacingPlaces(with replacement: (Substring) -> String) -> String {
        var text = ""
        var position = sentence.startIndex
        for place in places {
            text += sentence[position..<place.lowerBound].html + "<b>\(replacement(sentence[place]))</b>"
            position = place.upperBound
        }
        return text + sentence[position...].html
    }
}
