import Foundation
import WordModel

public enum JapaneseTokenizer {
    public static func check() throws { _ = try MeCab.loaded.get() }

    static func words(in text: String) -> [NSRange] { morphemes(in: text).map { NSRange($0.range, in: text) } }

    static func tokens(in text: String) -> [JapaneseReading.Token] {
        morphemes(in: text).map { morpheme in
            let piece = String(text[morpheme.range])
            let reading = Script.hasKanji(piece) ? morpheme.reading ?? piece : Script.hiragana(piece)
            return JapaneseReading.Token(range: morpheme.range, reading: reading)
        }
    }

    private static func morphemes(in text: String) -> [Morpheme] {
        do {
            return withWholeNumbers(try MeCab.loaded.get().morphemes(in: text), in: text)
        } catch {
            fatalError(error.localizedDescription)
        }
    }

    private static func withWholeNumbers(_ morphemes: [Morpheme], in text: String) -> [Morpheme] {
        let numbers = text.ranges(of: NUMBER)
        return morphemes.reduce(into: []) { joined, morpheme in
            guard let last = joined.last,
                numbers.contains(where: { $0.contains(last.range.lowerBound) && $0.upperBound >= morpheme.range.upperBound })
            else { return joined.append(morpheme) }
            joined[joined.count - 1] = Morpheme(range: last.range.lowerBound..<morpheme.range.upperBound, reading: nil)
        }
    }
}
