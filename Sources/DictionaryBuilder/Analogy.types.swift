extension Analogy {
    struct Model {
        let headword: String
        var inflection = ""
        let forms: [String]
    }

    struct Ending: Hashable {
        let inflection: String
        let text: Substring
    }

    struct Rule: Hashable {
        let removedCount: Int
        let added: Substring
    }

    enum LIMITS {
        static let MAX_ENDING_LENGTH = 5
        static let MIN_MODELS = 3
        static let MIN_SHARE_OF_MODELS = 0.5
    }
}
