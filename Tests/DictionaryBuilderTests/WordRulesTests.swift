import Foundation
import Lexicon
import Testing
import WordModel

@testable import DictionaryBuilder

struct WordRulesTests {
    private let sources = SourceFiles()

    private func lexicon(
        _ words: String..., language: String = "it", uniMorph: [String]? = nil
    ) async throws -> Lexicon {
        let output = sources.path("\(language).sqlite")
        let files = DictionarySources(
            wiktionary: try sources.compressedFile("words.gz", words + SourceFiles.fillers(language: language)),
            uniMorph: try uniMorph.map { try sources.file("forms", $0) })
        try await DictionaryBuilder.build(language, from: files, catalog: sources.catalog(), to: output)
        return try Lexicon(files: [output])
    }

    private func headwords(_ text: String, in lexicon: Lexicon, language: String = "it") -> [String] {
        lexicon.entries(for: text, language: language).map(\.headword)
    }

    private func word(
        _ headword: String, _ gloss: String, partOfSpeech: String = "rzeczownik", language: String = "it", tags: [String] = [],
        forms: [(text: String, tags: [String])] = []
    ) -> String {
        SourceFiles.word(
            headword, partOfSpeech: partOfSpeech, language: language, tags: tags, glosses: [gloss], forms: forms)
    }

    @Test func variantHasMeaningOfUsualSpelling() async throws {
        let found = try await lexicon(word("oscuro", "ciemny"), word("obscuro", "zob. oscuro"))
            .entries(for: "obscuro", language: "it")
        #expect(found.first?.headword == "obscuro")
        #expect(found.first?.senses == ["ciemny"])
    }

    @Test func comparativeLeadsAlsoToAdjective() async throws {
        let lexicon = try await lexicon(
            word("buono", "dobry", partOfSpeech: "przymiotnik"),
            word("migliore", "lepszy; stopień wyższy od: buono", partOfSpeech: "przymiotnik"))
        #expect(Set(headwords("migliore", in: lexicon)) == ["buono", "migliore"])
    }

    @Test func abbreviationIsFoundWithoutDot() async throws {
        #expect(try await headwords("ecc", in: lexicon(word("ecc.", "itd."))) == ["ecc."])
    }

    @Test func placeholderInEnglishPhraseStandsForPronouns() async throws {
        let lexicon = try await lexicon(word("change one's mind", "zmienić zdanie", language: "en"), language: "en")
        #expect(headwords("change my mind", in: lexicon, language: "en") == ["change one's mind"])
    }

    @Test func japaneseReadingIsTakenOutOfMeaning() async throws {
        let found = try await lexicon(word("猫", "ねこ → kot", language: "ja"), language: "ja")
            .entries(for: "ねこ", language: "ja")
        #expect(found.map(\.headword) == ["猫"])
        #expect(found.map(\.reading) == ["ねこ"])
        #expect(found.map(\.senses) == [["kot"]])
    }

    @Test func wordMadeFromAnotherOneSaysHow() async throws {
        let found = try await lexicon(word("casa", "dom"), word("casetta", "od: casa", tags: ["diminutive"]))
            .entries(for: "casetta", language: "it")
        #expect(found.map(\.senses) == [["zdrobnienie od: casa"]])
    }

    @Test func participleIsDeclinedLikeAdjective() async throws {
        let read = word("czytać", "odczytywać", partOfSpeech: "czasownik", language: "pl", forms: [("czytany", ["participle"])])
        #expect(try await headwords("czytanego", in: lexicon(read, language: "pl"), language: "pl") == ["czytać"])
    }

    @Test func pronunciationIsNotForm() async throws {
        let lexicon = try await lexicon(word("собака", "pies", forms: [("sobaka", ["transliteration"]), ("собаки", ["plural"])]))
        #expect(headwords("sobaka", in: lexicon).isEmpty)
        #expect(headwords("собаки", in: lexicon) == ["собака"])
    }

    @Test func missingInflectionIsGuessedFromSimilarWords() async throws {
        let lexicon = try await lexicon(
            word("rosa", "róża"), word("cosa", "rzecz"), word("posa", "poza"), word("dosa", "dawka"),
            uniMorph: ["rosa\trose\tN;PL", "cosa\tcose\tN;PL", "posa\tpose\tN;PL"])
        #expect(headwords("dose", in: lexicon) == ["dosa"])
    }

    @Test func headwordIsBeforeImportedFormOfAnotherWord() async throws {
        let lexicon = try await lexicon(
            word("abitare", "mieszkać", partOfSpeech: "czasownik"), word("abito", "ubranie"),
            uniMorph: ["abitare\tabito\tV;PRS"])
        #expect(headwords("abito", in: lexicon) == ["abito", "abitare"])
    }

    @Test(arguments: [("uk", "п'ять"), ("uz", "oʻzbek")])
    func everyApostropheIsTheSame(language: String, headword: String) async throws {
        let lexicon = try await lexicon(word(headword, "znaczenie", language: language), language: language)
        for apostrophe in ["'", "’", "‘", "ʼ", "ʻ"] {
            let text = headword.replacing(/['ʻ]/, with: apostrophe)
            #expect(headwords(text, in: lexicon, language: language) == [headword])
        }
    }

    @Test(arguments: [("es", true), ("gr", false), ("grc", false)])
    func onlyUsualCodesAreLanguages(code: String, isLanguage: Bool) { #expect(Wiktionary.hasUsualCode(code) == isLanguage) }
}
