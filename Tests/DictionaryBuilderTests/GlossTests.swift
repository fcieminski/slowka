import Testing

@testable import DictionaryBuilder

struct GlossTests {
    @Test(arguments: [
        ("(1.1) dom", "dom"),
        ("dom^([1])  rodzinny [2]", "dom rodzinny"),
        ("kot (zob. też pies)", "kot"),
        ("duży ; , mały", "duży; mały"),
        ("mebel (, drewniany ;)", "mebel (drewniany)"),
        ("stół, zob. mebel", "stół"),
        ("/ krzesło,", "krzesło"),
        ("młody żuraw", "młody żuraw"),
    ])
    func marksAreRemoved(gloss: String, expected: String) { #expect(Gloss.cleaned(gloss) == expected) }

    @Test(arguments: [
        ("lp od: casa", ["casa"], ""),
        ("3. os. lp cz. teraźniejszego od: hablar", ["hablar"], ""),
        ("zob. gran (wielki)", ["gran"], "wielki"),
        ("lm od: pie lub pies", ["pie", "pies"], ""),
        ("zob. ser → być", ["ser"], "być"),
        ("lm od: соба\u{301}ка", ["собака"], ""),
    ])
    func descriptionOfFormLeadsToHeadword(gloss: String, targets: [String], meaning: String) {
        let reference = Reference(gloss: gloss)
        #expect(reference?.targets == targets)
        #expect(reference?.meaning == meaning)
    }

    @Test(arguments: ["klucz od samochodu", "dom", "ktoś starszy od kogoś"])
    func usualMeaningIsNotReference(gloss: String) { #expect(Reference(gloss: gloss) == nil) }

    @Test func formOfNewWordIsGuessedFromSimilarWords() {
        let models = ["casa", "mesa", "rosa"].map { Analogy.Model(headword: $0, forms: [$0 + "s"]) }
        #expect(Analogy(models: models).forms(of: "cosa") == ["cosas"])
        #expect(Analogy(models: models).forms(of: "sol").isEmpty)
    }

    @Test func ruleLongerThanWordIsNotUsed() {
        let models = ["Aleja", "Bleja", "Cleja"].map { Analogy.Model(headword: $0, forms: ["zmiana"]) }
        #expect(Analogy(models: models).forms(of: "eja").isEmpty)
    }
}
