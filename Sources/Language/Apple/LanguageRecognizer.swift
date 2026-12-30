import Foundation
import NaturalLanguage
import WordModel

enum LanguageRecognizer {
    static func probabilities(of text: String) -> [String: Double] {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text.precomposedStringWithCanonicalMapping.replacingOccurrences(of: STRESS_MARK, with: ""))
        let hypotheses = recognizer.languageHypotheses(withMaximum: Languages.ALL.count)
        return Dictionary(
            hypotheses.map { (String($0.key.rawValue.prefix(LANGUAGE_CODE_LENGTH)), $0.value) }, uniquingKeysWith: +)
    }
}
