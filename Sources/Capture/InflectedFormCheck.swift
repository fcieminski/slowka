import Foundation
import Language
import Lexicon
import WordModel

struct InflectedFormCheck {
    let lexicon: Lexicon
    let surface: String
    let textAfter: Substring?
    let entry: LexiconEntry
    let priority: Int
    let base: BaseForm

    var isInflected: Bool {
        if entry.isVerbOrAdjective { return false }
        if isTeFormBeforeHelperVerb { return true }
        return Script.hasKanji(surface) ? isInflectedKanji : isInflectedKana
    }

    private var isTeFormBeforeHelperVerb: Bool {
        (isLesson(base.priority) || base.priority <= priority)
            && Self.TE_ENDINGS.contains(where: surface.hasSuffix)
            && textAfter?.matches(Self.HELPER_VERB_AFTER_TE) == true
    }

    private var isInflectedKanji: Bool {
        guard Self.KANJI_ENDINGS.contains(where: surface.hasSuffix), !entry.partOfSpeech.hasPrefix(PART_OF_SPEECH.NOUN)
        else { return false }
        return isPredicate || isLessKnownThanBase
    }

    private var isPredicate: Bool {
        entry.partOfSpeech == PART_OF_SPEECH.PRENOMINAL && textAfter?.matches(Self.WORDS_AFTER_PREDICATE) == true
    }

    private var isLessKnownThanBase: Bool {
        let basePriorities = lexicon.japaneseHeadwords(of: base.text)
            .filter { base.entries.contains($0.id) && $0.headword == base.text }
            .map(\.priority)
        guard let basePriority = basePriorities.min(), isLesson(basePriority),
            let itself = lexicon.japaneseHeadwords(of: surface).first(where: { $0.id == entry.id })
        else { return false }
        let hasOtherSpelling = itself.headword != surface
        return !isLesson(itself.priority) || (hasOtherSpelling && basePriority < itself.priority)
    }

    private var isInflectedKana: Bool {
        guard Self.KANA_ENDINGS.contains(where: surface.hasSuffix) else { return false }
        guard isUsuallyWrittenInKanji else { return isLesson(base.priority) && !isLesson(priority) }
        if base.priority != priority { return base.priority < priority }
        return !lexicon.isUsualReading(surface, of: entry.headword)
    }

    private var isUsuallyWrittenInKanji: Bool {
        Script.hasKanji(entry.headword) && !entry.partOfSpeech.contains(PART_OF_SPEECH.ADVERB)
    }

    private func isLesson(_ priority: Int) -> Bool { priority < JapaneseHeadword.FIRST_NON_LESSON_PRIORITY }
}
