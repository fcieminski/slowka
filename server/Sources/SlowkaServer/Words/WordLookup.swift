import Capture
import Foundation
import Hummingbird
import Language
import Lexicon
import WordModel

struct WordLookup: Sendable {
    private let builder: WordBuilder

    init(lexicon: Lexicon) { builder = WordBuilder(lexicon: lexicon, userLanguages: Self.LANGUAGES) }

    func look(up text: String) throws -> LookupReply {
        guard !text.isLonger(than: WORD_LIMITS.SENTENCE) else { throw CaptureError.tooLong }
        return switch try builder.build(Selection(text: text)) {
        case .word(let word): LookupReply(card: card(of: inSupportedLanguage(word)))
        case .sentence(let choice): LookupReply(choice: textChoice(choice))
        }
    }

    func card(at place: PlaceRequest) throws -> WordCard {
        guard !place.text.isLonger(than: WORD_LIMITS.SENTENCE) else { throw CaptureError.tooLong }
        let size = place.text.utf16.count
        guard (0..<size).contains(place.start), (1...size - place.start).contains(place.length),
            let range = Range(NSRange(location: place.start, length: place.length), in: place.text)
        else { throw HTTPError(.unprocessableContent, message: MESSAGES.NO_PLACE) }
        let word = builder.word(in: place.text, range: range, origin: "")
        guard !word.surface.isEmpty else { throw CaptureError.empty }
        return card(of: inSupportedLanguage(word))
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
            otherEntries: Array(others.prefix(Self.MAX_OTHER_ENTRIES)))
    }

    private func plain(_ text: String) -> [RubySegment] { [RubySegment(base: text, ruby: "")] }

    private func plainSentence(of word: Word) -> [SentencePiece] {
        word.sentence.isEmpty ? [] : [SentencePiece(segments: plain(word.sentence), isWord: false)]
    }

    private func inSupportedLanguage(_ word: Word) -> Word {
        Self.LANGUAGES.contains(word.language) ? word : builder.changing(word, toLanguage: LANGUAGE_CODES.ENGLISH)
    }

    private func textChoice(_ choice: SentenceChoice) -> TextChoice {
        TextChoice(text: choice.text, pieces: choice.pieces.map { textPiece($0, in: choice.text) })
    }

    private func textPiece(_ piece: SentenceChoice.Piece, in text: String) -> TextPiece {
        let range = NSRange(piece.range, in: text)
        return TextPiece(text: piece.text, isWord: piece.isWord, start: range.location, length: range.length)
    }
}
