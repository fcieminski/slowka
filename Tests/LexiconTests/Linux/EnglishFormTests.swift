import TestSupport
import Testing

@testable import Lexicon

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct EnglishFormTests {
    @Test(arguments: [
        ("fewer", "few"), ("fewest", "few"), ("basics", "basic"), ("thirds", "third"), ("archived", "archive"),
        ("theses", "thesis"),
        ("panicked", "panic"), ("picnicking", "picnic"),
    ])
    func rareFormLeadsToItsHeadword(form: String, headword: String) throws {
        let lexicon = try TestDictionaries.LEXICON.get()
        #expect(lexicon.entries(for: form, language: "en").first?.headword == headword)
    }
}
