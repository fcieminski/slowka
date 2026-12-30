import TestSupport
import Testing

@testable import Lexicon

@Suite(.enabled(if: TestDictionary.IS_BUILT, "\(TestDictionary.HOW_TO_BUILD)"))
struct EnglishFormTests {
    @Test(arguments: [
        ("fewer", "few"), ("fewest", "few"), ("basics", "basic"), ("thirds", "third"), ("archived", "archive"),
        ("theses", "thesis"),
        ("panicked", "panic"), ("picnicking", "picnic"),
    ])
    func rareFormLeadsToItsHeadword(form: String, headword: String) throws {
        let lexicon = try Lexicon(path: TestDictionary.PATH)
        #expect(lexicon.entries(for: form, language: "en").first?.headword == headword)
    }
}
