import Lexicon
import TestSupport
import Testing

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct SystemTaggerTests {
    private let lexicon: Lexicon

    init() throws { lexicon = try TestDictionaries.LEXICON.get() }

    @Test(arguments: CASES.PARTS_OF_SPEECH)
    func sentenceTellsPartOfSpeech(example: PartOfSpeech) throws {
        let best = try #require(lexicon.entries(for: example.word, language: "en", sentence: example.sentence).first)
        #expect(best.partOfSpeech == example.partOfSpeech)
        if let meaning = example.meaning { #expect(best.senses.contains { $0.contains(meaning) }) }
    }

    @Test(arguments: [("fr", "chevaux", "cheval"), ("es", "tengo", "tener")])
    func irregularFormLeadsToItsHeadword(language: String, form: String, headword: String) {
        #expect(lexicon.entries(for: form, language: language).contains { $0.headword == headword })
        #expect(lexicon.contains(form, language: language))
        #expect(lexicon.languages(containing: form, among: ["en", language]) == [language])
    }
}
