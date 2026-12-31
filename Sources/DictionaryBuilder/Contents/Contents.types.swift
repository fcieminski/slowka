struct WordKey: Hashable, Sendable {
    let headword: String
    let label: String
}

struct PartOfSpeech: Hashable {
    let label: String
    let jmdictNames: [String]
}

struct Entry {
    let key: WordKey
    let reading: String
    let partOfSpeech: Int
    let source: Source
    let senses: [String]
    let priority: Int
}

struct Form {
    let order: [Int]
    let isInflected: Bool
    let headword: String?
    let reading: String?
}

struct RankedForm {
    let text: String
    let rank: Int
    let entry: Int
    let form: Form
}

enum Source: Int, Sendable {
    case mazurek = 1
    case wiktionary
    case uniMorph
    case wikDict
}

struct SourceDetails {
    let name: String
    let license: String
    let licenseURL: String
    let url: String
}
