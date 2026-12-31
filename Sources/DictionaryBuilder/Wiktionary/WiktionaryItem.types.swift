struct WiktionaryItem: Decodable {
    struct Sense: Decodable {
        let glosses: [String]?
        let tags: [String]?
    }

    struct Form: Decodable {
        let form: String
        let tags: [String]?
    }

    struct Translation: Decodable {
        let language: String
        let word: String?

        enum CodingKeys: String, CodingKey {
            case language = "lang_code"
            case word
        }
    }

    let title: String?
    let redirect: String?
    let word: String?
    let language: String?
    let languageName: String?
    let partOfSpeech: String?
    let tags: [String]?
    let senses: [Sense]?
    let forms: [Form]?
    let translations: [Translation]?

    enum CodingKeys: String, CodingKey {
        case title, redirect, word, tags, senses, forms, translations
        case language = "lang_code"
        case languageName = "lang"
        case partOfSpeech = "pos_title"
    }
}
