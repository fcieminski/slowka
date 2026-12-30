import Foundation
import WordModel

public enum JapaneseReading {
    public static func reading(of text: String) -> String {
        let reading = JapaneseTokenizer.tokens(in: text).map(\.reading).joined()
        return Script.hasKanji(reading) ? "" : reading
    }

    public static func reading(of word: Range<String.Index>, in sentence: String) -> String {
        let inside = JapaneseTokenizer.tokens(in: sentence).filter { $0.range.overlaps(word) }
        let isWhole = inside.first?.range.lowerBound == word.lowerBound && inside.last?.range.upperBound == word.upperBound
        return isWhole ? inside.map(\.reading).joined() : reading(of: String(sentence[word]))
    }

    public static func ruby(headword: String, reading: String) -> [RubySegment] {
        let runs = runs(of: headword)
        guard runs.contains(where: { !$0.isKana }), !reading.isEmpty else { return [RubySegment(base: headword, ruby: "")] }
        let search = RubyAlignment(runs: runs, reading: Array(Script.hiragana(reading)))
        return search.mostEven() ?? [RubySegment(base: headword, ruby: reading)]
    }

    public static func ruby(form: String, headword: String, reading: String) -> [RubySegment]? {
        ruby(form: form, headword: headword, headwordRuby: ruby(headword: headword, reading: reading))
    }

    public static func ruby(form: String, headword: String, headwordRuby: [RubySegment]) -> [RubySegment]? {
        guard form != headword else { return headwordRuby }
        let stem = form.commonPrefix(with: headword)
        guard !Script.hasKanji(String(form.dropFirst(stem.count))), !hasChangingReading(headword) else { return nil }
        var rest = form[...]
        var segments: [RubySegment] = []
        for segment in headwordRuby {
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
}

extension [RubySegment] {
    public var reading: String { map { $0.ruby.isEmpty ? Script.hiragana($0.base) : $0.ruby }.joined() }
}
