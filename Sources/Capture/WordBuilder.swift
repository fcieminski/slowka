import Foundation
import Language
import Lexicon
import WordModel

public struct WordBuilder: Sendable {
    public let lexicon: Lexicon
    let finder: WordFinder
    private let userLanguages: [String]
    private let detector: LanguageDetector
    private let japanese: JapaneseEntries

    public init(lexicon: Lexicon, userLanguages: [String]) {
        self.lexicon = lexicon
        self.userLanguages = userLanguages
        let japanese = JapaneseEntries(lexicon: lexicon)
        self.japanese = japanese
        detector = LanguageDetector(userLanguages: userLanguages) {
            lexicon.languages(containing: $0, among: userLanguages)
        }
        finder = WordFinder {
            lexicon.contains($0, language: LANGUAGE_CODES.JAPANESE) || !japanese.inflection.baseForms(of: $0).isEmpty
        }
    }

    public func build(_ selection: Selection) throws -> CaptureResult {
        guard selection.text.count <= LIMITS.MAX_SELECTION_LENGTH else { throw CaptureError.tooLong }
        let text = wholeInflectedWord(selection) ?? TextCleaner.word(selection.text)
        guard text.contains(where: \.isLetter) else { throw CaptureError.empty }

        let sentence = sentence(around: selection)
        let whole = word(text, in: sentence, origin: selection.origin)
        if whole.meaningSource == .dictionary { return .word(withFormFromSentence(whole)) }

        let abbreviation = word(text + ".", in: sentence, origin: selection.origin)
        if abbreviation.meaningSource == .dictionary { return .word(abbreviation) }

        let content = finder.words(in: text).filter { isWord(text[$0]) }
        if content.count <= 1 {
            let surface = content.first.map { String(text[$0]) } ?? text
            return .word(word(surface, in: sentence, origin: selection.origin))
        }
        return .sentence(choice(of: TextCleaner.sentence(selection.text), in: sentence, origin: selection.origin))
    }

    public func wordRange(in text: String, at index: String.Index) -> Range<String.Index>? {
        finder.word(in: text, at: index)
    }

    public func word(in text: String, range: Range<String.Index>, origin: String, furigana: String? = nil) -> Word {
        let surface = TextCleaner.word(String(text[range]))
        let sentence = sentence(in: text, around: range, joinsLines: false, without: surface)
        return word(surface, in: sentence, origin: origin, furigana: furigana)
    }

    public func entries(for word: Word, wordStart: String.Index? = nil, furigana: String? = nil) -> [LexiconEntry] {
        guard userLanguages.contains(word.language) else { return [] }
        return entriesInAnyDictionary(for: word, wordStart: wordStart, furigana: furigana)
    }

    func entriesInAnyDictionary(for word: Word, wordStart: String.Index? = nil, furigana: String? = nil) -> [LexiconEntry] {
        let isJapanese = word.language == LANGUAGE_CODES.JAPANESE
        let found =
            isJapanese ? japanese.entries(for: word, wordStart: wordStart) : foreignEntries(for: word, wordStart: wordStart)
        guard let furigana else { return found }
        return found.movingFirst { hasFurigana(furigana, $0) }
    }

    public func applying(_ entry: LexiconEntry, to word: Word) -> Word {
        var changed = word
        changed.headword = entry.headword
        changed.reading = entry.reading
        changed.partOfSpeech = entry.partOfSpeech
        changed.meaning = entry.senses.prefix(LIMITS.MAX_SENSES).joined(separator: "\n")
        changed.meaningSource = .dictionary
        let isUsual = entry.reading.isEmpty || lexicon.isUsualReading(entry.reading, of: entry.headword)
        changed.spokenForm = isUsual ? .written : .reading
        return changed
    }

    public func changing(_ word: Word, toLanguage language: String) -> Word {
        var unedited = word
        unedited.headword = word.surface
        let known = entriesInAnyDictionary(for: unedited)
        let isCorrected = word.headword != word.surface && !known.contains { $0.headword == word.headword }
        var changed = withBestEntry(
            Word(
                id: word.id, language: language, headword: isCorrected ? word.headword : word.surface, surface: word.surface,
                sentence: word.sentence, origin: word.origin, isLearned: word.isLearned, createdAt: word.createdAt))
        if word.meaningSource == .user {
            changed.meaning = word.meaning
            changed.meaningSource = .user
        }
        return changed
    }

    private func isWord(_ text: Substring) -> Bool {
        TextCleaner.word(String(text)).contains(where: \.isLetter) && !WordFinder.isJapaneseParticle(String(text))
    }

    private func place(of selection: Selection) -> Range<String.Index>? {
        let context = selection.context
        func distance(_ place: Range<String.Index>) -> Int {
            abs(place.lowerBound.utf16Offset(in: context) - selection.offset)
        }
        return context.ranges(of: selection.text.trimmingCharacters(in: .whitespacesAndNewlines))
            .min { distance($0) < distance($1) }
    }

    private func wholeInflectedWord(_ selection: Selection) -> String? {
        guard Script.hasKanji(selection.text), let place = place(of: selection) else { return nil }
        let context = selection.context
        let ending = context[place.upperBound...].prefix { $0.unicodeScalars.allSatisfy(Script.isHiragana) }
        let text = String(context[place.lowerBound..<ending.endIndex])
        guard let word = finder.words(in: text).first.map({ String(text[$0]) }), word.count > context[place].count else {
            return nil
        }
        let best = entries(for: Word(language: LANGUAGE_CODES.JAPANESE, headword: word)).first
        return best?.isVerbOrAdjective == true ? word : nil
    }

    private func sentence(around selection: Selection) -> FoundSentence {
        if let place = place(of: selection) {
            return sentence(in: selection.context, around: place, joinsLines: selection.joinsLines, without: selection.text)
        }
        let typed = tidy(FoundSentence(selection.context), without: selection.text)
        return typed.text.count > LIMITS.MAX_SENTENCE_LENGTH ? FoundSentence("") : typed
    }

    private func sentence(in text: String, around place: Range<String.Index>, joinsLines: Bool, without word: String)
        -> FoundSentence
    {
        let whole = tidy(WordFinder.sentence(in: text, around: place, joinsLines: joinsLines), without: word)
        guard whole.text.count > LIMITS.MAX_SENTENCE_LENGTH else { return whole }
        let part = finder.sentencePart(in: text, around: place, joinsLines: joinsLines, length: LIMITS.MAX_SENTENCE_LENGTH)
        return tidy(part, without: word)
    }

    private func tidy(_ found: FoundSentence, without word: String) -> FoundSentence {
        let sentence = TextCleaner.withoutListMark(TextCleaner.sentence(found.text))
        guard TextCleaner.word(sentence) != TextCleaner.word(word) else { return FoundSentence("") }
        return FoundSentence(sentence, endingFromWord: TextCleaner.sentence(found.endingFromWord))
    }

    private func withFormFromSentence(_ word: Word) -> Word {
        let sentence = word.sentence
        guard !sentence.contains(word.surface) else { return word }
        let form = finder.words(in: sentence).first { range in
            let found = self.word(
                String(sentence[range]), in: FoundSentence(sentence, wordStart: range.lowerBound), origin: word.origin)
            return found.headword == word.headword
        }
        guard let form else { return word }
        var changed = word
        changed.surface = String(sentence[form])
        return changed
    }

    private func choice(of fragment: String, in sentence: FoundSentence, origin: String) -> SentenceChoice {
        guard let place = sentence.text.place(of: fragment, from: sentence.wordStart) else {
            return choice(fragment.startIndex..<fragment.endIndex, in: fragment, origin: origin)
        }
        return choice(place, in: sentence.text, origin: origin)
    }

    private func choice(_ shown: Range<String.Index>, in text: String, origin: String) -> SentenceChoice {
        var pieces: [SentenceChoice.Piece] = []
        func append(_ range: Range<String.Index>, isWord: Bool) {
            guard !range.isEmpty else { return }
            pieces.append(.init(id: pieces.count, text: String(text[range]), isWord: isWord, range: range))
        }
        var end = shown.lowerBound
        for range in finder.words(in: text) where range.overlaps(shown) {
            if end < range.lowerBound { append(end..<range.lowerBound, isWord: false) }
            append(range, isWord: isWord(text[range]))
            end = range.upperBound
        }
        if end < shown.upperBound { append(end..<shown.upperBound, isWord: false) }
        return SentenceChoice(text: text, origin: origin, pieces: pieces)
    }

    private func foreignEntries(for word: Word, wordStart: String.Index?) -> [LexiconEntry] {
        [word.surface, word.headword].flatMap {
            lexicon.entries(for: $0, language: word.language, sentence: word.sentence, wordStart: wordStart)
        }
        .unique(by: \.id)
    }

    private func hasFurigana(_ furigana: String, _ entry: LexiconEntry) -> Bool {
        let ruby = JapaneseReading.ruby(headword: entry.headword, reading: entry.reading).map(\.ruby).joined()
        return ruby == furigana || entry.reading == furigana
    }

    private func word(_ surface: String, in sentence: FoundSentence, origin: String, furigana: String? = nil) -> Word {
        let guess = detector.detect(word: surface, sentence: sentence.text)
        let word = Word(
            language: guess.code, headword: surface, sentence: sentence.text, origin: origin, needsReview: !guess.isCertain)
        return withBestEntry(word, wordStart: sentence.wordStart, furigana: furigana)
    }

    private func withBestEntry(_ word: Word, wordStart: String.Index? = nil, furigana: String? = nil) -> Word {
        if let best = entries(for: word, wordStart: wordStart, furigana: furigana).first { return applying(best, to: word) }
        guard word.language == LANGUAGE_CODES.JAPANESE, Script.hasKanji(word.headword) else { return word }
        var changed = word
        changed.reading = furigana ?? JapaneseReading.reading(of: word.headword)
        return changed
    }
}
