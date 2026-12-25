import Language
import Lexicon
import WordModel

struct JapaneseEntries: Sendable {
    let lexicon: Lexicon
    let inflection: JapaneseInflection

    init(lexicon: Lexicon) {
        self.lexicon = lexicon
        inflection = JapaneseInflection { Self.headwords(of: $0, in: lexicon) }
    }

    func entries(for word: Word, wordStart: String.Index?) -> [LexiconEntry] {
        let place = word.sentence.place(of: word.surface, from: wordStart)
        let textAfter = place.map { word.sentence[$0.upperBound...] }
        let hinted = likelyEntries(for: word, textAfter: textAfter).movingFirst { entry in
            ContextHint.ALL.contains { hint in
                hint.headword == entry.headword && hint.reading == entry.reading
                    && place.map { hint.fits($0, in: word.sentence) } == true
            }
        }
        guard !Script.hasKanji(word.surface), textAfter?.hasPrefix(Self.OBJECT_PARTICLE) == true else { return hinted }
        return hinted.movingFirst { $0.partOfSpeech.hasPrefix(PART_OF_SPEECH.NOUN) }
    }

    private func likelyEntries(for word: Word, textAfter: Substring?) -> [LexiconEntry] {
        (forms(of: word.surface, textAfter: textAfter) + [Form(text: word.headword)]).flatMap { form in
            let entries = lexicon.entries(for: form.text, language: LANGUAGE_CODES.JAPANESE)
            return entries.filter { form.inflectedEntries.contains($0.id) } + entries
        }
        .unique(by: \.id)
    }

    private func forms(of surface: String, textAfter: Substring?) -> [Form] {
        let bases = inflection.baseForms(of: surface)
        let itself = [Form(text: surface)]
        let forms = bases.map { Form(text: $0.text, inflectedEntries: $0.entries) }
        guard let base = bases.first, !base.isRare else { return itself + forms }
        return isInflected(surface, from: base, textAfter: textAfter) ? forms + itself : itself + forms
    }

    private func isInflected(_ surface: String, from base: BaseForm, textAfter: Substring?) -> Bool {
        let priority = lexicon.japaneseHeadwords(of: surface).map(\.priority).min() ?? .max
        guard priority < JapaneseHeadword.RARE_PRIORITY,
            let entry = lexicon.entries(for: surface, language: LANGUAGE_CODES.JAPANESE).first
        else { return true }
        return InflectedFormCheck(
            lexicon: lexicon, surface: surface, textAfter: textAfter, entry: entry, priority: priority, base: base
        ).isInflected
    }

    private static func headwords(of form: String, in lexicon: Lexicon) -> [JapaneseHeadword] {
        lexicon.japaneseHeadwords(of: form).map { entry in
            let priorities = [entry.priority] + nouns(ofSuruVerb: entry.headword, in: lexicon).map(\.priority)
            return JapaneseHeadword(id: entry.id, partsOfSpeech: entry.partsOfSpeech, priority: priorities.min()!)
        }
    }

    private static func nouns(ofSuruVerb verb: String, in lexicon: Lexicon) -> [LexiconHeadword] {
        guard verb.hasSuffix(SURU.VERB), verb != SURU.VERB else { return [] }
        let noun = String(verb.dropLast(SURU.VERB.count))
        return lexicon.japaneseHeadwords(of: noun).filter {
            $0.headword == noun && $0.partsOfSpeech.contains(SURU.NOUN_PART_OF_SPEECH)
        }
    }
}
