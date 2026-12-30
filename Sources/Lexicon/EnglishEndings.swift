import Foundation
import WordModel

enum EnglishEndings {
    static func bases(of word: String, endings: [Ending] = ALL) -> [(base: String, partsOfSpeech: Set<String>)] {
        endings.filter { word.hasSuffix($0.text) }.flatMap { ending in
            let stem = String(word.dropLast(ending.text.count))
            let minLength = ending.partsOfSpeech.contains(PART_OF_SPEECH.NOUN) ? LIMITS.MIN_NOUN_LENGTH : LIMITS.MIN_BASE_LENGTH
            return bases(of: stem, before: ending).filter { $0.count >= minLength }.map { ($0, ending.partsOfSpeech) }
        }
    }

    private static func bases(of stem: String, before ending: Ending) -> [String] {
        let bases = ending.replacements.map { stem + $0 }.filter { $0 != stem || takesEnding(stem, ending.text) }
        let endsWithDoubledLetter = stem.count > 1 && stem.last == stem.dropLast().last
        guard ending.text != PLURAL, ending.replacements.contains(""), endsWithDoubledLetter else { return bases }
        return bases + [String(stem.dropLast())]
    }

    private static func takesEnding(_ stem: String, _ ending: String) -> Bool {
        if ending == LONG_PLURAL { return LETTERS_BEFORE_LONG_PLURAL.contains(where: stem.hasSuffix) }
        let doublesLastConsonant = stem.wholeMatch(of: SHORT_STEM_WITH_SINGLE_CONSONANT) != nil
        return !DOUBLING_LAST_CONSONANT.contains(ending) || !doublesLastConsonant
    }
}
