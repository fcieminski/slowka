import Foundation
import WordModel

public enum JapaneseReading {
    public static func reading(of text: String) -> String { tokens(in: text).map(\.reading).joined() }

    public static func reading(of word: Range<String.Index>, in sentence: String) -> String {
        let inside = tokens(in: sentence).filter { $0.range.overlaps(word) }
        let isWhole = inside.first?.range.lowerBound == word.lowerBound && inside.last?.range.upperBound == word.upperBound
        return isWhole ? inside.map(\.reading).joined() : reading(of: String(sentence[word]))
    }

    private static func tokens(in text: String) -> [Token] {
        let string = text as CFString
        let all = CFRange(location: 0, length: CFStringGetLength(string))
        let tokenizer = CFStringTokenizerCreate(
            nil, string, all, kCFStringTokenizerUnitWordBoundary, Locale(identifier: LANGUAGE_CODES.JAPANESE) as CFLocale)
        var tokens: [Token] = []
        while !CFStringTokenizerAdvanceToNextToken(tokenizer).isEmpty {
            let token = CFStringTokenizerGetCurrentTokenRange(tokenizer)
            guard let range = Range(NSRange(location: token.location, length: token.length), in: text) else { continue }
            let piece = String(text[range])
            let latin =
                CFStringTokenizerCopyCurrentTokenAttribute(tokenizer, kCFStringTokenizerAttributeLatinTranscription) as? String
            let kana = Script.hasKanji(piece) ? latin?.applyingTransform(.latinToHiragana, reverse: false) : nil
            tokens.append(Token(range: range, reading: kana ?? Script.hiragana(piece)))
        }
        return tokens
    }

    public static func ruby(headword: String, reading: String) -> [RubySegment] {
        let runs = runs(of: headword)
        guard runs.contains(where: { !$0.isKana }), !reading.isEmpty else { return [RubySegment(base: headword, ruby: "")] }
        let best = alignments(runs[...], with: Script.hiragana(reading)[...]).min { unevenness($0) < unevenness($1) }
        return best ?? [RubySegment(base: headword, ruby: reading)]
    }

    public static func ruby(form: String, headword: String, reading: String) -> [RubySegment]? {
        guard form != headword else { return ruby(headword: headword, reading: reading) }
        let stem = form.commonPrefix(with: headword)
        guard !Script.hasKanji(String(form.dropFirst(stem.count))), !hasChangingReading(headword) else { return nil }
        var rest = form[...]
        var segments: [RubySegment] = []
        for segment in ruby(headword: headword, reading: reading) {
            guard rest.hasPrefix(segment.base) else {
                guard segment.ruby.isEmpty else { return nil }
                break
            }
            segments.append(segment)
            rest = rest.dropFirst(segment.base.count)
        }
        return segments + [RubySegment(base: String(rest), ruby: "")]
    }

    public static func hasChangingReading(_ verb: String) -> Bool { verb.hasSuffix(VERB_WITH_CHANGING_READING) }

    private static func isPlainKana(_ character: Character) -> Bool {
        character.isKana && !KANA_READ_LIKE_KANJI.contains(character)
    }

    private static func runs(of headword: String) -> [Run] {
        headword.reduce(into: []) { runs, character in
            let isKana = isPlainKana(character)
            if runs.last?.isKana == isKana {
                runs[runs.count - 1].text.append(character)
            } else {
                runs.append(Run(text: String(character), isKana: isKana))
            }
        }
    }

    private static func alignments(_ runs: ArraySlice<Run>, with reading: Substring) -> [[RubySegment]] {
        guard let run = runs.first else { return reading.isEmpty ? [[]] : [] }
        guard let first = reading.first else { return [] }
        if run.isKana {
            guard reading.hasPrefix(Script.hiragana(run.text)) else { return [] }
            return alignments(runs.dropFirst(), with: reading.dropFirst(run.text.count)).map {
                [RubySegment(base: run.text, ruby: "")] + $0
            }
        }
        guard !KANA_NEVER_FIRST_IN_READING.contains(first) else { return [] }
        return (1...reading.count).flatMap { length in
            let segment = RubySegment(base: run.text, ruby: String(reading.prefix(length)))
            return alignments(runs.dropFirst(), with: reading.dropFirst(length)).map { [segment] + $0 }
        }
    }

    private static func unevenness(_ segments: [RubySegment]) -> Double {
        segments.map { Double($0.ruby.count * $0.ruby.count) / Double($0.base.count) }.reduce(0, +)
    }
}

extension [RubySegment] {
    public var reading: String { map { $0.ruby.isEmpty ? Script.hiragana($0.base) : $0.ruby }.joined() }
}
