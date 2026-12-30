import WordModel

enum LanguageRecognizer {
    static func probabilities(of text: String) -> [String: Double] {
        [Script.isUnspaced(text) ? LANGUAGE_CODES.JAPANESE : LANGUAGE_CODES.ENGLISH: 1]
    }
}
