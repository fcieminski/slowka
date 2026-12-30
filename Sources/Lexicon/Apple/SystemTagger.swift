import NaturalLanguage
import WordModel

enum SystemTagger {
    static func tags(of word: String, at place: Range<String.Index>?, in sentence: String, language: String) -> Tags {
        guard LANGUAGES.contains(language) else { return Tags(lemmas: [], partsOfSpeech: []) }
        let text = place == nil ? word : sentence
        let range = place ?? text.startIndex..<text.endIndex
        let tagger = tagger(for: text, language: NLLanguage(rawValue: language))

        func tag(_ scheme: NLTagScheme) -> NLTag? {
            let (tag, found) = tagger.tag(at: range.lowerBound, unit: .word, scheme: scheme)
            return found == range ? tag : nil
        }
        var lexicalClass = place.flatMap { _ in tag(.lexicalClass) }
        if language == LANGUAGE_CODES.ENGLISH {
            lexicalClass = lexicalClass.map { EnglishSentence.correctedTag($0, at: range, in: sentence) }
        }
        let lemmas = tag(.lemma).map { [$0.rawValue] } ?? []
        return Tags(lemmas: lemmas, partsOfSpeech: lexicalClass.flatMap { PARTS_OF_SPEECH[$0] } ?? [])
    }

    static func tagger(for text: String, language: NLLanguage) -> NLTagger {
        let tagger = NLTagger(tagSchemes: [.lemma, .lexicalClass])
        tagger.string = text
        tagger.setLanguage(language, range: text.startIndex..<text.endIndex)
        return tagger
    }
}
