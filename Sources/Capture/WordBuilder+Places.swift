import Lexicon
import WordModel

extension WordBuilder {
    public func places(of word: Word) -> [Range<String.Index>] {
        let sentence = word.sentence
        let places = sentence.places(of: word.surface)
        guard places.count != 1 else { return places }

        let words = finder.words(in: sentence)
        let hasKanji = Script.hasKanji(word.surface)
        func isWhole(_ place: Range<String.Index>) -> Bool {
            let startsWord = !isInsideRun(place.lowerBound, of: sentence) || words.contains { $0.lowerBound == place.lowerBound }
            let endsWord = !isInsideRun(place.upperBound, of: sentence) || words.contains { $0.upperBound == place.upperBound }
            let hasWrittenEnding = hasKanji && sentence[place].unicodeScalars.last.map(Script.isHiragana) == true
            return startsWord && (endsWord || hasWrittenEnding)
        }
        return [places.filter(isWhole), places, sentence.places(of: word.headword).filter(isWhole)].first { !$0.isEmpty } ?? []
    }

    private func isInsideRun(_ index: String.Index, of text: String) -> Bool {
        guard index > text.startIndex, index < text.endIndex else { return false }
        let left = text.unicodeScalars[text.unicodeScalars.index(before: index)]
        let right = text.unicodeScalars[index]
        return Self.CHARACTER_KINDS.contains { $0(left) && $0(right) }
    }
}
