import Foundation
import WordModel

public enum JapaneseTokenizer {
    public static func check() throws {}

    static func words(in text: String) -> [NSRange] {
        pieces(of: text, unit: kCFStringTokenizerUnitWord) { _, place in place }
    }

    static func tokens(in text: String) -> [JapaneseReading.Token] {
        pieces(of: text, unit: kCFStringTokenizerUnitWordBoundary) { tokenizer, place in
            guard let range = Range(place, in: text) else { return nil }
            let piece = String(text[range])
            let latin =
                CFStringTokenizerCopyCurrentTokenAttribute(tokenizer, kCFStringTokenizerAttributeLatinTranscription) as? String
            let kana = Script.hasKanji(piece) ? latin?.applyingTransform(.latinToHiragana, reverse: false) : nil
            return JapaneseReading.Token(range: range, reading: kana ?? Script.hiragana(piece))
        }
    }

    private static func pieces<Piece>(
        of text: String, unit: CFOptionFlags, _ piece: (CFStringTokenizer, NSRange) -> Piece?
    ) -> [Piece] {
        let string = text as CFString
        let all = CFRange(location: 0, length: CFStringGetLength(string))
        let locale = Locale(identifier: LANGUAGE_CODES.JAPANESE) as CFLocale
        guard let tokenizer = CFStringTokenizerCreate(nil, string, all, unit, locale) else { return [] }
        var pieces: [Piece] = []
        while !CFStringTokenizerAdvanceToNextToken(tokenizer).isEmpty {
            let token = CFStringTokenizerGetCurrentTokenRange(tokenizer)
            if let next = piece(tokenizer, NSRange(location: token.location, length: token.length)) { pieces.append(next) }
        }
        return pieces
    }
}
