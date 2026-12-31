import Foundation

struct Wiktionary: Sendable {
    private(set) var languages: [String: WiktionaryLanguage] = [:]
    private(set) var redirects: [Redirect] = []
    private(set) var translations: [ForeignWord: [Translation]] = [:]

    init(_ file: URL, isNeeded: @escaping @Sendable (String) -> Bool = hasUsualCode) async throws {
        let lines = try await LineFile.map(file) { line in
            guard let item = try? JSONDecoder().decode(WiktionaryItem.self, from: line) else { throw DictionaryError.damaged }
            return WiktionaryLine(item, isNeeded: isNeeded)
        }
        lines.forEach { add($0) }
    }

    static func hasUsualCode(_ language: String) -> Bool {
        language.count == LANGUAGE_CODE_LENGTH && !CODES_WITHOUT_LANGUAGE.contains(language)
    }

    private mutating func add(_ line: WiktionaryLine) {
        switch line {
        case .redirect(let redirect): redirects.append(redirect)
        case .word(let key, let word, let language, let languageName, let foreignWords):
            languages[language, default: WiktionaryLanguage(name: languageName)].words.merge(word, into: key)
            let translation = Translation(word: key.headword, label: key.label, languageCount: word.languageCount)
            for foreignWord in foreignWords { translations[foreignWord, default: []].append(translation) }
        }
    }
}

extension WiktionaryLine {
    init?(_ item: WiktionaryItem, isNeeded: (String) -> Bool) {
        if let title = item.title, let target = item.redirect {
            self = .redirect(Redirect(title: title, target: target))
            return
        }
        guard let language = item.language, let headword = item.word, isNeeded(language) else { return nil }
        let foreignWords = Set(
            (item.translations ?? []).compactMap { found in
                found.word.map { ForeignWord(language: found.language, text: $0) }
            })
        var word = WiktionaryWord(item, headword: headword)
        word.languageCount = Set(foreignWords.map(\.language)).count
        self = .word(
            WordKey(headword: headword, label: LABELS.label(of: item.partOfSpeech ?? "")), word, language: language,
            languageName: item.languageName ?? language, translations: Array(foreignWords))
    }
}

extension LABELS {
    static func label(of title: String) -> String { title.hasPrefix(PROVERB) ? PROVERB : OF_TITLE[title] ?? title }
}
