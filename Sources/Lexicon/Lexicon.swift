import Foundation
import WordModel

public final class Lexicon: Sendable {
    private let dictionaries: [String: LexiconDatabase]

    public init(files: [URL]) throws {
        let opened = try files.map { try LexiconDatabase(file: $0) }
        dictionaries = Dictionary(uniqueKeysWithValues: opened.map { ($0.language, $0) })
    }

    public convenience init(folder: URL) throws {
        let files = Self.files(in: folder)
        guard !files.isEmpty else { throw LexiconFileError(path: folder.path) }
        try self.init(files: files)
    }

    public static func files(in folder: URL) -> [URL] {
        let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        return (files ?? []).filter { $0.pathExtension == FILE_TYPE }
    }

    public static func canRead(_ file: URL) -> Bool { (try? LexiconDatabase(file: file))?.isWhole == true }

    public var languages: Set<String> { Set(dictionaries.keys) }

    public var sources: [DictionarySource] {
        dictionaries.values.flatMap(\.sources).unique { $0 }.sorted { ($0.name, $0.downloadedOn) < ($1.name, $1.downloadedOn) }
    }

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
        if !stored(form, language: language).isEmpty { return true }
        let lemmas = SystemTagger.tags(of: form, at: nil, in: "", language: language).lemmas
        return !matches(for: form, language: language, lemmas: lemmas).isEmpty
    }

    public func languages(containing form: String, among candidates: [String]) -> Set<String> {
        let headwords = candidates.reduce(into: [String: [String]]()) { found, language in
            let headwords = spellings(of: form, language: language).flatMap {
                dictionaries[language]?.headwords(containing: $0) ?? []
            }
            if !headwords.isEmpty { found[language] = headwords }
        }
        let all = Set(headwords.keys)
        guard !Script.isUnspaced(form) else { return all }
        let sameCase = all.filter { headwords[$0]!.contains { hasNoMoreCapitals($0, than: form) } }
        let byRules = Self.LANGUAGES_WITH_RULES.intersection(candidates).subtracting(all)
            .filter { contains(form, language: $0) }
        return (sameCase.isEmpty ? all : sameCase).union(byRules)
    }

    public func japaneseHeadwords(of form: String) -> [LexiconHeadword] {
        dictionaries[LANGUAGE_CODES.JAPANESE]?.japaneseHeadwords(of: form) ?? []
    }

    public func isUsualReading(_ reading: String, of headword: String) -> Bool {
        guard Script.hasKanji(headword),
            let usual = stored(headword, language: LANGUAGE_CODES.JAPANESE).first
        else { return true }
        return usual.entry.reading == Script.hiragana(reading)
    }

    private func stored(_ form: String, language: String) -> [LexiconMatch] {
        spellings(of: form, language: language).flatMap { dictionaries[language]?.matches($0) ?? [] }
    }

    private func spellings(of form: String, language: String) -> [String] {
        guard Self.LANGUAGES_WITH_DOTLESS_I.contains(language), form.contains("I") else { return [form] }
        return [form.replacing("I", with: Self.DOTLESS_I), form]
    }

    private func matches(for form: String, language: String, lemmas: [String]) -> [LexiconMatch] {
        let words = form.split(whereSeparator: \.isWhitespace).map(String.init)
        var found = stored(form, language: language)
        if found.isEmpty, language == LANGUAGE_CODES.ENGLISH,
            form.folded.hasSuffix(Self.ENGLISH_POSSESSIVE)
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
        guard known.allSatisfy(\.isImported) else { return known }
        let suggested = lemmas.filter { $0.folded != word.folded }
            .flatMap { headwords($0, language: language) }
        guard !known.isEmpty else { return suggested }
        return known + suggested.map { LexiconMatch(entry: $0.entry, isInflected: true, rank: .max) }
    }

    private func englishBases(of word: String) -> [LexiconMatch] {
        EnglishEndings.bases(of: word.folded).flatMap { base, partsOfSpeech in
            headwords(base, language: LANGUAGE_CODES.ENGLISH).filter {
                partsOfSpeech.contains($0.entry.partOfSpeech) && hasNoMoreCapitals($0.entry.headword, than: word)
            }
        }
    }

    private func headwords(_ text: String, language: String) -> [LexiconMatch] {
        stored(text, language: language).filter { !$0.isInflected }.map {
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
        let bases = bases(of: word, stored: stored(word, language: language), language: language, lemmas: [])
        return ([word] + bases.map(\.entry.headword)).unique { $0 }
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
