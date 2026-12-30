import Foundation
import WordModel

public final class Lexicon: Sendable {
    private let database: LexiconDatabase
    public var sources: [DictionarySource] { database.sources }

    public init(path: String) throws { database = try LexiconDatabase(path: path) }

    public func entries(for form: String, language: String, sentence: String = "", wordStart: String.Index? = nil)
        -> [LexiconEntry]
    {
        let place = sentence.wholeWord(form, from: wordStart)
        let tags = SystemTagger.tags(of: form, at: place, in: sentence, language: language)
        let found = matches(for: form, language: language, lemmas: tags.lemmas)
        guard found.count > 1, language != LANGUAGE_CODES.JAPANESE else { return found.map(\.entry) }
        let capital = Capital(form, at: place, in: sentence)
        return found.map { (match: $0, order: order(of: $0, tags: tags, capital: capital)) }
            .sorted { $0.order.lexicographicallyPrecedes($1.order) }
            .map(\.match.entry)
    }

    public func contains(_ form: String, language: String) -> Bool {
        if !database.matches(form, language: language).isEmpty { return true }
        let lemmas = SystemTagger.tags(of: form, at: nil, in: "", language: language).lemmas
        return !matches(for: form, language: language, lemmas: lemmas).isEmpty
    }

    public func languages(containing form: String) -> Set<String> {
        let headwords = database.headwords(containing: form)
        let all = Set(headwords.map(\.language))
        guard !Script.isUnspaced(form) else { return all }
        let sameCase = Set(headwords.filter { hasNoMoreCapitals($0.headword, than: form) }.map(\.language))
        let byRules = Self.LANGUAGES_WITH_RULES.subtracting(all).filter { contains(form, language: $0) }
        return (sameCase.isEmpty ? all : sameCase).union(byRules)
    }

    public func japaneseHeadwords(of form: String) -> [LexiconHeadword] { database.japaneseHeadwords(of: form) }

    public func isUsualReading(_ reading: String, of headword: String) -> Bool {
        guard Script.hasKanji(headword),
            let usual = database.matches(headword, language: LANGUAGE_CODES.JAPANESE).first
        else { return true }
        return usual.entry.reading == Script.hiragana(reading)
    }

    private func matches(for form: String, language: String, lemmas: [String]) -> [LexiconMatch] {
        let words = form.split(whereSeparator: \.isWhitespace).map(String.init)
        var found = database.matches(form, language: language)
        if found.isEmpty, language == LANGUAGE_CODES.ENGLISH,
            LexiconDatabase.fold(form).hasSuffix(Self.ENGLISH_POSSESSIVE)
        {
            return matches(for: String(form.dropLast(Self.ENGLISH_POSSESSIVE.count)), language: language, lemmas: lemmas)
        }
        if words.count == 1 {
            found += bases(of: form, stored: found, language: language, lemmas: lemmas)
        } else if words.count <= LIMITS.MAX_PHRASE_WORDS {
            found += phrases(words, language: language)
        }
        return found.unique(by: \.entry.id)
    }

    private func bases(of word: String, stored: [LexiconMatch], language: String, lemmas: [String]) -> [LexiconMatch] {
        let known = stored.filter(\.isInflected) + (language == LANGUAGE_CODES.ENGLISH ? englishBases(of: word) : [])
        guard known.isEmpty else { return known }
        return lemmas.filter { LexiconDatabase.fold($0) != LexiconDatabase.fold(word) }
            .flatMap { headwords($0, language: language) }
    }

    private func englishBases(of word: String) -> [LexiconMatch] {
        EnglishEndings.bases(of: LexiconDatabase.fold(word)).flatMap { base, partsOfSpeech in
            headwords(base, language: LANGUAGE_CODES.ENGLISH).filter {
                partsOfSpeech.contains($0.entry.partOfSpeech) && hasNoMoreCapitals($0.entry.headword, than: word)
            }
        }
    }

    private func headwords(_ text: String, language: String) -> [LexiconMatch] {
        database.matches(text, language: language).filter { !$0.isInflected }.map {
            let rank = $0.rank / RANK_WEIGHTS.HEADWORD * RANK_WEIGHTS.INFLECTED_FORM
            return LexiconMatch(entry: $0.entry, isInflected: true, rank: rank)
        }
    }

    private func phrases(_ words: [String], language: String) -> [LexiconMatch] {
        let texts = words.reduce([""]) { texts, word in
            let forms = baseForms(of: word, language: language).prefix(LIMITS.MAX_FORMS_OF_PHRASE_WORD)
            return texts.flatMap { text in forms.map { text.isEmpty ? $0 : text + " " + $0 } }
        }
        let found = texts.dropFirst().flatMap { headwords($0, language: language) }
        guard found.isEmpty, language == LANGUAGE_CODES.POLISH, words.contains(Self.POLISH_REFLEXIVE) else { return found }
        let withoutReflexive = words.filter { $0 != Self.POLISH_REFLEXIVE }.joined(separator: " ")
        return matches(for: withoutReflexive, language: language, lemmas: [])
    }

    private func baseForms(of word: String, language: String) -> [String] {
        let stored = database.matches(word, language: language)
        return bases(of: word, stored: stored, language: language, lemmas: []).reduce(into: [word]) { forms, base in
            if !forms.contains(base.entry.headword) { forms.append(base.entry.headword) }
        }
    }

    private func hasNoMoreCapitals(_ headword: String, than form: String) -> Bool {
        Capital.count(in: headword) <= Capital.count(in: form)
    }

    private func order(of match: LexiconMatch, tags: SystemTagger.Tags, capital: Capital) -> [Int64] {
        let otherCapital: Int64 = capital.disagrees(with: match.entry.headword) ? 1 : 0
        let partOfSpeech = Int64(tags.partsOfSpeech.firstIndex(of: match.entry.partOfSpeech) ?? tags.partsOfSpeech.count)
        return [otherCapital, partOfSpeech, match.rank, match.entry.id]
    }
}
