import TestSupport

struct PartOfSpeech: Decodable {
    let sentence: String
    let word: String
    let partOfSpeech: String
    let meaning: String?
}

enum CASES {
    static let PARTS_OF_SPEECH: [PartOfSpeech] = TestCases.load("parts-of-speech", from: .module)
}
