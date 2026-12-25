public struct JapaneseHeadword: Sendable {
    public let id: Int64
    public let partsOfSpeech: [String]
    public let priority: Int

    public init(id: Int64, partsOfSpeech: [String], priority: Int) {
        self.id = id
        self.partsOfSpeech = partsOfSpeech
        self.priority = priority
    }
}

public struct BaseForm: Sendable {
    public let text: String
    public let entries: Set<Int64>
    public let priority: Int
    public var isRare: Bool { priority >= JapaneseHeadword.RARE_PRIORITY }

    init(_ text: String, _ headwords: [JapaneseHeadword]) {
        self.text = text
        entries = Set(headwords.map(\.id))
        priority = headwords.map(\.priority).min() ?? .max
    }
}

struct WordShape: OptionSet, Hashable, Sendable {
    let rawValue: Int

    static let ICHIDAN = WordShape(rawValue: 1 << 0)
    static let GODAN = WordShape(rawValue: 1 << 1)
    static let IKU = WordShape(rawValue: 1 << 2)
    static let ARU = WordShape(rawValue: 1 << 3)
    static let SURU = WordShape(rawValue: 1 << 4)
    static let KURU = WordShape(rawValue: 1 << 5)
    static let SURU_NOUN = WordShape(rawValue: 1 << 6)
    static let ADJECTIVE = WordShape(rawValue: 1 << 7)
    static let NA_ADJECTIVE = WordShape(rawValue: 1 << 8)
    static let COPULA = WordShape(rawValue: 1 << 9)
    static let TE = WordShape(rawValue: 1 << 10)
    static let STEM = WordShape(rawValue: 1 << 11)
    static let NEGATIVE_STEM = WordShape(rawValue: 1 << 12)
    static let WHOLE = WordShape(rawValue: 1 << 13)

    static let DICTIONARY_FORM: WordShape = [
        .ICHIDAN, .GODAN, .IKU, .ARU, .SURU, .KURU, .SURU_NOUN, .ADJECTIVE, .NA_ADJECTIVE, .COPULA,
    ]
    static let UNTOUCHED = DICTIONARY_FORM.union(.WHOLE)
}

struct InflectionRule: Sendable {
    let ending: String
    let replacement: String
    let appliesTo: WordShape
    let result: WordShape

    init(_ ending: String, _ replacement: String, _ appliesTo: WordShape, _ result: WordShape) {
        self.ending = ending
        self.replacement = replacement
        self.appliesTo = appliesTo
        self.result = result
    }
}

struct GodanRow: Sendable {
    let u: String
    let a: String
    let i: String
    let e: String
    let o: String
    let te: String
}

extension JapaneseInflection {
    struct Piece: Hashable {
        let text: String
        let shape: WordShape
    }

    struct Candidate {
        let base: BaseForm
        let steps: Int

        var order: (Int, Int, Int) { (base.isRare ? 1 : 0, steps, base.priority) }
    }
}
