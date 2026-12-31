import Foundation
import Language
import Lexicon
import WordModel

struct SentenceFurigana {
    private typealias Place = Range<String.Index>

    private let builder: WordBuilder
    private let word: Word
    private let wordRuby: [RubySegment]
    private let sentence: String
    private let wordsWithKanji: [Range<String.Index>]

    init(builder: WordBuilder, word: Word) {
        self.builder = builder
        self.word = word
        wordRuby = JapaneseReading.ruby(headword: word.headword, reading: word.reading)
        sentence = word.sentence
        let words = word.language == LANGUAGE_CODES.JAPANESE ? builder.finder.words(in: word.sentence) : []
        wordsWithKanji = words.filter { Script.hasKanji(String(word.sentence[$0])) }
    }

    func segments(ofWordIn place: Range<String.Index>) -> [RubySegment] {
        let known =
            word.reading.isEmpty
            ? nil : JapaneseReading.ruby(form: String(sentence[place]), headword: word.headword, headwordRuby: wordRuby)
        return known ?? segments(in: place) { ruby(over: $0.clamped(to: place)) }
    }

    func segments(aroundWordIn part: Range<String.Index>) -> [RubySegment] {
        segments(in: part) { found in
            let rest = found.clamped(to: part)
            return rest == found ? ruby(over: found) : ruby(over: rest, of: found)
        }
    }

    private func segments(in part: Place, ruby: (Place) -> [RubySegment]) -> [RubySegment] {
        var segments: [RubySegment] = []
        var end = part.lowerBound
        func appendPlain(to next: String.Index) {
            if end < next { segments.append(RubySegment(base: String(sentence[end..<next]), ruby: "")) }
        }
        for found in wordsWithKanji where found.overlaps(part) {
            let shown = found.clamped(to: part)
            appendPlain(to: shown.lowerBound)
            segments += ruby(found)
            end = shown.upperBound
        }
        appendPlain(to: part.upperBound)
        return segments
    }

    private func ruby(over rest: Place, of longer: Place) -> [RubySegment] {
        let before = segments(ofWordIn: longer.lowerBound..<rest.lowerBound).reading
        let after = segments(ofWordIn: rest.upperBound..<longer.upperBound).reading
        let whole = ruby(over: longer).reading
        let fits = whole.hasPrefix(before) && whole.hasSuffix(after) && whole.count > before.count + after.count
        let reading = fits ? String(whole.dropFirst(before.count).dropLast(after.count)) : ""
        return JapaneseReading.ruby(headword: String(sentence[rest]), reading: reading)
    }

    private func ruby(over place: Place) -> [RubySegment] {
        let form = String(sentence[place])
        if let hint = ContextHint.FOR_FURIGANA.first(where: { $0.headword == form && $0.fits(place, in: sentence) }) {
            return JapaneseReading.ruby(headword: form, reading: hint.reading)
        }
        if Self.COUNTERS_READ_DEPENDING_ON_NUMBER.contains(form), sentence[..<place.lowerBound].contains(PATTERNS.NUMBER_BEFORE) {
            return [RubySegment(base: form, ruby: "")]
        }
        if form.contains(PATTERNS.CAUSATIVE_OF_COME) {
            let reading = JapaneseReading.reading(of: form.replacing(PATTERNS.CAUSATIVE_OF_COME, with: "こ"))
            return JapaneseReading.ruby(headword: form, reading: reading)
        }
        let hasDigits = form.contains(PATTERNS.WRITTEN_DIGIT)
        let spelling = hasDigits ? form.applyingTransform(.fullwidthToHalfwidth, reverse: true) ?? form : form
        let entry = entry(for: spelling, at: place)
        if let entry, let ruby = ruby(over: form, spelledAs: spelling, from: entry) { return ruby }
        let guess = hasDigits ? "" : JapaneseReading.reading(of: place, in: sentence)
        return JapaneseReading.ruby(headword: form, reading: isBelievable(guess, for: entry) ? guess : "")
    }

    private func entry(for spelling: String, at place: Place) -> LexiconEntry? {
        let word = Word(language: LANGUAGE_CODES.JAPANESE, headword: spelling, sentence: sentence)
        return builder.entriesInAnyDictionary(for: word, wordStart: place.lowerBound).first { !$0.reading.isEmpty }
    }

    private func ruby(over form: String, spelledAs spelling: String, from entry: LexiconEntry) -> [RubySegment]? {
        let spelled = builder.lexicon.entries(for: spelling, language: LANGUAGE_CODES.JAPANESE)
        let isDictionaryForm = spelled.contains { $0.id == entry.id }
        return JapaneseReading.ruby(form: form, headword: isDictionaryForm ? form : entry.headword, reading: entry.reading)
    }

    private func isBelievable(_ guess: String, for entry: LexiconEntry?) -> Bool {
        guard guess.unicodeScalars.allSatisfy(Script.isKana) else { return false }
        guard let entry, !JapaneseReading.hasChangingReading(entry.headword) else { return true }
        return guess.contains(entry.reading.dropLast())
    }
}
