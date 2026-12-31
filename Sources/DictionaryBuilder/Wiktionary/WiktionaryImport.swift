import Lexicon
import WordModel

final class WiktionaryImport {
    let dictionary: DictionaryContents
    private(set) var popularities: [WordKey: Int] = [:]
    private var words: WordList
    private let redirects: [Redirect]
    private let popularity: (WordKey, [String]) -> Int
    private var labels: [String: [String]] = [:]
    private var entries: [String: [(label: String, entry: Int)]] = [:]
    private var weights: [Int: Double] = [:]
    private let mazurekForms: Set<String>

    init(
        _ words: WordList, redirects: [Redirect] = [], into dictionary: DictionaryContents,
        popularity: @escaping (WordKey, [String]) -> Int
    ) {
        self.words = words
        self.redirects = redirects
        self.dictionary = dictionary
        self.popularity = popularity
        mazurekForms = dictionary.knownForms
        for key in words.keys { labels[key.headword, default: []].append(key.label) }
    }

    func run() {
        let headwords = words.keys.filter { words[$0].isEntry }
        for key in headwords { addEntry(key, senses: words[key].senses) }
        if dictionary.language == LANGUAGE_CODES.POLISH { PolishForms.complete(&words) }
        addVariants()
        addForms()
        addRedirects()
    }

    func knows(_ headword: String) -> Bool { entries[headword] != nil }

    func headwords(label: String) -> Set<String> {
        Set(entries.filter { $0.value.contains { $0.label == label } }.keys)
    }

    func addWord(_ key: WordKey, senses: [String], source: Source) {
        words[key] = WiktionaryWord(senses: senses)
        labels[key.headword, default: []].append(key.label)
        addEntry(key, senses: senses, source: source)
    }

    func addImportedForm(_ form: String, of key: WordKey) {
        let found = entries[key.headword] ?? []
        let isVerb = key.label == PART_OF_SPEECH.VERB
        let exact = found.filter { $0.label == key.label }
        let similar = found.filter { $0.label.hasPrefix(PART_OF_SPEECH.VERB) == isVerb }
        for (_, entry) in exact.isEmpty ? similar : exact {
            let rank = Self.RANK_AFTER_HEADWORDS - rounded(weights[entry]!)
            dictionary.addForm(form, of: entry, order: [rank], isInflected: true)
        }
    }

    private func addVariants() {
        let variants = words.keys.compactMap { key -> (key: WordKey, original: Int)? in
            let word = words[key]
            guard !word.isEntry, let original = word.variantOf.first else { return nil }
            return resolve(original, label: key.label).first.map { (key, $0) }
        }
        for variant in variants { addEntry(variant.key, senses: dictionary.entry(variant.original).senses) }
    }

    private func addForms() {
        for key in words.keys {
            let word = words[key]
            let linked = linkReferences(of: word, key)
            for target in word.comparisonOf {
                for entry in resolve(target, label: key.label) { addForm(key.headword, of: entry, .form) }
            }
            let own = entry(of: key)
            if own == nil, linked.isEmpty, !word.senses.isEmpty { addEntry(key, senses: word.senses) }
            for entry in own.map({ [$0] }) ?? linked.unique(by: \.self) { addInflection(of: word, to: entry) }
        }
    }

    private func addRedirects() {
        for redirect in redirects {
            for (_, entry) in entries[redirect.target] ?? [] { addForm(redirect.title, of: entry, .form) }
        }
    }

    private func entry(of key: WordKey) -> Int? { entries[key.headword]?.first { $0.label == key.label }?.entry }

    private func addEntry(_ key: WordKey, senses: [String], source: Source = .wiktionary) {
        var reading = ""
        var senses = senses
        if dictionary.language == LANGUAGE_CODES.JAPANESE {
            guard !mazurekForms.contains(key.headword.folded) else { return }
            (reading, senses) = JapaneseSenses.split(senses)
        }
        let entry = dictionary.addEntry(key, reading: reading, source: source, senses: senses.unique(by: \.self))
        entries[key.headword, default: []].append((key.label, entry))
        weights[entry] = weight(of: key, senses: senses)
        addForm(key.headword, of: entry, .headword, isInflected: false)
        for text in otherSpellings(of: key.headword, reading: reading) { addForm(text, of: entry, .form, isInflected: false) }
    }

    private func addForm(_ text: String, of entry: Int, _ kind: FormKind, isInflected: Bool = true) {
        dictionary.addForm(text, of: entry, order: order(of: entry, kind), isInflected: isInflected)
    }

    private func order(of entry: Int, _ kind: FormKind) -> [Int] {
        guard dictionary.language != LANGUAGE_CODES.JAPANESE else { return Self.ORDER_AFTER_MAZUREK }
        let kinds = Self.RANK_WEIGHTS[dictionary.language] ?? Self.OTHER_RANK_WEIGHTS
        return [-rounded(kinds[kind]! * weights[entry]!)]
    }

    private func rounded(_ number: Double) -> Int { Int(number.rounded(.toNearestOrEven)) }

    private func weight(of key: WordKey, senses: [String]) -> Double {
        let popularity = max(words[key].languageCount, popularity(key, senses))
        popularities[key] = popularity
        let mostSenses = labels[key.headword]!
            .map { words[WordKey(headword: key.headword, label: $0)].senses.count }.max()!
        return Double((popularity + 1) * senses.count) / Double(max(senses.count, mostSenses))
    }

    private func resolve(_ headword: String, label: String, seen: Set<String> = []) -> [Int] {
        guard !seen.contains(headword) else { return [] }
        if let found = entries[headword] {
            let exact = found.filter { $0.label == label }
            return (exact.isEmpty ? found : exact).map(\.entry)
        }
        return (labels[headword] ?? []).flatMap { other in
            words[WordKey(headword: headword, label: other)].references.flatMap(\.targets).flatMap {
                resolve($0, label: other, seen: seen.union([headword]))
            }
        }
    }

    private func linkReferences(of word: WiktionaryWord, _ key: WordKey) -> [Int] {
        word.references.flatMap { reference in
            let found = reference.targets.flatMap { resolve($0, label: key.label) }
            let hasOwnMeaning = word.isEntry && !reference.meaning.isEmpty
            for entry in found {
                let isPlainForm = dictionary.entry(entry).key.label == key.label && !hasOwnMeaning
                addForm(key.headword, of: entry, isPlainForm ? .form : .derivedForm)
            }
            return found
        }
    }

    private func addInflection(of word: WiktionaryWord, to entry: Int) {
        for (kind, forms) in [(FormKind.form, word.forms), (.derivedForm, word.derivedForms)] {
            for form in forms {
                addForm(form, of: entry, kind)
                if dictionary.language == LANGUAGE_CODES.POLISH, form.hasSuffix(Self.REFLEXIVE_ENDING) {
                    addForm(String(form.dropLast(Self.REFLEXIVE_ENDING.count)), of: entry, .derivedForm)
                }
            }
        }
    }

    private func otherSpellings(of headword: String, reading: String) -> [String] {
        var spellings = reading.isEmpty ? [] : [reading]
        if headword.last == Self.ABBREVIATION_END { spellings.append(String(headword.dropLast())) }
        guard dictionary.language == LANGUAGE_CODES.ENGLISH else { return spellings }
        let parts = headword.split(separator: " ").map(String.init)
        for (placeholder, pronouns) in Self.PRONOUN_PLACEHOLDERS where parts.contains(placeholder) {
            spellings += pronouns.map { headword.replacing(placeholder, with: $0) }
        }
        return spellings
    }
}
