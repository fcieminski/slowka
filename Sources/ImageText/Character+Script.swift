import WordModel

extension Character {
    var isLatinLetter: Bool { isLetter && !isUnspaced }

    var isFullWidth: Bool {
        isUnspaced
            || unicodeScalars.contains {
                CODE_POINTS.JAPANESE_PUNCTUATION.contains($0.value) || CODE_POINTS.FULL_WIDTH_FORMS.contains($0.value)
            }
    }
}
