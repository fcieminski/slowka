struct ForeignWord: Hashable, Sendable {
    let language: String
    let text: String
}

struct Translation: Sendable {
    let word: String
    let label: String
    let languageCount: Int
}

struct Redirect: Sendable {
    let title: String
    let target: String
}

struct Reference: Sendable {
    let targets: [String]
    let meaning: String
}

enum WiktionaryLine: Sendable {
    case redirect(Redirect)
    case word(WordKey, WiktionaryWord, language: String, languageName: String, translations: [ForeignWord])
}

struct WiktionaryLanguage: Sendable {
    let name: String
    var words = WordList()
}

enum FormKind {
    case headword, form, derivedForm
}
