import Foundation
import WordModel

public enum JapaneseReading {
    public static func reading(of text: String) -> String {
        let string = text as CFString
        let all = CFRange(location: 0, length: CFStringGetLength(string))
        let tokenizer = CFStringTokenizerCreate(
            nil, string, all, kCFStringTokenizerUnitWordBoundary, Locale(identifier: LANGUAGE_CODES.JAPANESE) as CFLocale)
        var reading = ""
        while !CFStringTokenizerAdvanceToNextToken(tokenizer).isEmpty {
            let token = CFStringTokenizerGetCurrentTokenRange(tokenizer)
            let piece = (text as NSString).substring(with: NSRange(location: token.location, length: token.length))
            let latin =
                CFStringTokenizerCopyCurrentTokenAttribute(tokenizer, kCFStringTokenizerAttributeLatinTranscription) as? String
            let kana = Script.hasKanji(piece) ? latin?.applyingTransform(.latinToHiragana, reverse: false) : nil
            reading += kana ?? Script.hiragana(piece)
        }
        return reading
    }

    public static func ruby(headword: String, reading: String) -> [RubySegment] {
        let runs = runs(of: headword)
        guard runs.contains(where: { !$0.isKana }), !reading.isEmpty else { return [RubySegment(base: headword, ruby: "")] }
        let best = alignments(runs[...], with: Script.hiragana(reading)[...]).min { unevenness($0) < unevenness($1) }
        return best ?? [RubySegment(base: headword, ruby: reading)]
    }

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
