extension UniMorph {
    struct Row: Sendable {
        let headword: String
        let form: String
        let label: String
        let gender: Gender?
    }

    struct Gender: Sendable {
        let name: String
        let isSingular: Bool
    }

    struct GenderedWord: Hashable {
        let headword: String
        let gender: String
    }
}
