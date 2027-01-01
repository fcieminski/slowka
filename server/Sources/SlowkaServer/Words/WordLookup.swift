import Capture
import Foundation
import Hummingbird
import Language
import Lexicon
import WordModel

struct WordLookup: Sendable {
    private let builder: WordBuilder
    private let languages: [String]

    init(lexicon: Lexicon, languages: [String]) {
        builder = WordBuilder(lexicon: lexicon, userLanguages: languages)
        self.languages = languages
    }

    func look(up text: String) throws -> LookupReply {
        guard !text.isLonger(than: WORD_LIMITS.SENTENCE) else { throw CaptureError.tooLong }
        return switch try builder.build(Selection(text: text)) {
        case .word(let word): LookupReply(card: card(of: word))
        case .sentence(let choice): LookupReply(choice: TextChoice(choice))
        }
    }

    func find(_ selected: SelectionRequest) throws -> CaptureResult {
        guard !selected.text.isLonger(than: WORD_LIMITS.SENTENCE), !selected.context.isLonger(than: WORD_LIMITS.CONTEXT) else {
            throw CaptureError.tooLong
        }
        return try builder.build(
            Selection(
                text: selected.text.cleaned, context: selected.context.cleaned, offset: max(selected.offset, 0),
                origin: selected.origin))
    }

    func card(at place: PlaceRequest) throws -> WordCard { card(of: try word(at: place)) }

    func word(at place: PlaceRequest) throws -> Word {
        guard !place.text.isLonger(than: WORD_LIMITS.SENTENCE) else { throw CaptureError.tooLong }
        let size = place.text.utf16.count
        guard (0..<size).contains(place.start), (1...size - place.start).contains(place.length),
            let range = Range(NSRange(location: place.start, length: place.length), in: place.text)
        else { throw HTTPError(.unprocessableContent, message: MESSAGES.NO_PLACE) }
        let word = builder.word(in: place.text, range: range, origin: place.origin ?? "")
        guard !word.surface.isEmpty else { throw CaptureError.empty }
        return word
    }

    func card(of word: Word) -> WordCard {
        guard !word.isTooLongToAnalyze else {
            return WordCard(word: word, ruby: plain(word.headword), sentence: plainSentence(of: word), otherEntries: [])
        }
        var analyzed = word
        if word.sentence.isLonger(than: WORD_LIMITS.SENTENCE) { analyzed.sentence = "" }
        let others = builder.entries(for: analyzed).map { builder.applying($0, to: word) }
            .filter { $0.meaning != word.meaning || $0.headword != word.headword }
        return WordCard(
            word: word,
            ruby: JapaneseReading.ruby(headword: word.headword, reading: word.reading),
            sentence: analyzed.sentence == word.sentence ? builder.sentencePieces(of: word) : plainSentence(of: word),
            otherEntries: others.prefix(Self.MAX_OTHER_ENTRIES) + entriesInOtherLanguages(for: analyzed))
    }

    private func entriesInOtherLanguages(for word: Word) -> [Word] {
        var untranslated = word
        untranslated.meaning = ""
        untranslated.meaningSource = .none
        return languages.filter { $0 != word.language }
            .map { builder.changing(untranslated, toLanguage: $0) }
            .filter { $0.meaningSource == .dictionary }
    }

    private func plain(_ text: String) -> [RubySegment] { [RubySegment(base: text, ruby: "")] }

    private func plainSentence(of word: Word) -> [SentencePiece] {
        word.sentence.isEmpty ? [] : [SentencePiece(segments: plain(word.sentence), isWord: false)]
    }
}
