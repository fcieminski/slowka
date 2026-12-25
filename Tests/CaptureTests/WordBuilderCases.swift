import Capture
import TestSupport

struct Homograph: Decodable {
    let word: String
    let sentence: String
    let headword: String
    let reading: String
}

struct InflectedForm: Decodable {
    let word: String
    let sentence: String
    let headword: String
}

struct WordPlaces: Decodable {
    let language: String
    let word: String
    let sentence: String
    let withGaps: String
}

struct RepeatedWord: Decodable {
    let word: String
    let sentence: String
    let found: [[String]]
}

struct UnexpectedResult: Error {
    let result: CaptureResult
}

enum CASES {
    static let HOMOGRAPHS: [Homograph] = TestCases.load("homographs", from: .module)
    static let INFLECTED_FORMS: [InflectedForm] = TestCases.load("inflected-forms", from: .module)
    static let WORD_PLACES: [WordPlaces] = TestCases.load("word-places", from: .module)
    static let REPEATED_WORDS: [RepeatedWord] = TestCases.load("repeated-words", from: .module)
}
