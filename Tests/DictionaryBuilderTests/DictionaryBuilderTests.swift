import Foundation
import Lexicon
import TestSupport
import Testing

@testable import DictionaryBuilder

struct DictionaryBuilderTests {
    private let sources = SourceFiles()

    private func build(
        _ lines: [String], uniMorph: [String]? = nil, wikDict: URL? = nil, catalog: DictionaryCatalog? = nil
    ) async throws -> Lexicon {
        let folder = sources.path(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let output = folder.appending(path: "es.sqlite")
        let files = DictionarySources(
            wiktionary: try sources.compressedFile("es.jsonl.gz", lines + SourceFiles.FILLERS),
            uniMorph: try uniMorph.map { try sources.file("spa", $0) }, wikDict: wikDict)
        try await DictionaryBuilder.build("es", from: files, catalog: catalog ?? sources.catalog(), to: output)
        #expect(Lexicon.canRead(output))
        return try Lexicon(files: [output])
    }

    private func meanings(_ text: String, in lexicon: Lexicon) -> [String] {
        lexicon.entries(for: text, language: "es").map { "\($0.headword): \($0.senses.joined(separator: "; "))" }
    }

    @Test func inflectedFormLeadsToItsHeadword() async throws {
        let lexicon = try await build([
            SourceFiles.word("casa", glosses: ["(1.1) dom"], forms: [("casas", ["plural"])]),
            SourceFiles.word("casitas", glosses: ["lp od: casa"]),
        ])
        #expect(meanings("casa", in: lexicon) == ["casa: dom"])
        #expect(meanings("casas", in: lexicon) == ["casa: dom"])
        #expect(meanings("casitas", in: lexicon) == ["casa: dom"])
    }

    @Test func otherLanguagesAreLeftOut() async throws {
        let lexicon = try await build([
            SourceFiles.word("mesa", glosses: ["stół"]),
            SourceFiles.word("mesa", language: "pt", glosses: ["biurko"]),
        ])
        #expect(meanings("mesa", in: lexicon) == ["mesa: stół"])
    }

    @Test func redirectIsAnotherFormOfWord() async throws {
        let lexicon = try await build(
            [SourceFiles.word("solo", partOfSpeech: "przysłówek", glosses: ["tylko"])],
            catalog: sources.catalog(redirects: [Redirect(title: "sólo", target: "solo")]))
        #expect(meanings("sólo", in: lexicon) == ["solo: tylko"])
    }

    @Test func popularityFromCatalogDecidesWhichMeaningIsFirst() async throws {
        let lines = [
            SourceFiles.word("banca", glosses: ["ławka"], forms: [("bancas", ["plural"])]),
            SourceFiles.word("banco", glosses: ["bank"], forms: [("bancas", ["plural"])]),
        ]
        #expect(try await meanings("bancas", in: build(lines)) == ["banca: ławka", "banco: bank"])
        let catalog = try sources.catalog([WordKey(headword: "banco", label: "rzeczownik"): 40])
        #expect(try await meanings("bancas", in: build(lines, catalog: catalog)) == ["banco: bank", "banca: ławka"])
    }

    @Test func inflectionComesAlsoFromUniMorph() async throws {
        let lexicon = try await build(
            [
                SourceFiles.word("hermana", glosses: ["siostra"]),
                SourceFiles.word("hermano", glosses: ["brat"]),
                SourceFiles.word("hablar", partOfSpeech: "czasownik", glosses: ["mówić"]),
            ],
            uniMorph: [
                "hermano\thermana\tN;FEM;SG", "hermano\thermanas\tN;FEM;PL", "hermano\thermanos\tN;MASC;PL",
                "hablar\thablado\tV.PTCP;PST", "hablar\the hablado\tV;PRF",
            ])
        #expect(meanings("hermanas", in: lexicon) == ["hermana: siostra"])
        #expect(meanings("hermanos", in: lexicon) == ["hermano: brat"])
        #expect(meanings("hablado", in: lexicon) == ["hablar: mówić"])
        #expect(Set(lexicon.sources.map(\.name)) == ["Polski Wikisłownik", "Odmiana słów UniMorph"])
    }

    @Test func wikDictAddsOnlyMissingWords() async throws {
        let wikDict = try sources.wikDict([
            ("casa", "spa/casa__Sustantivo__1", "budynek", true), ("video", "spa/video__Sustantivo__1", "wideo | film", true),
            ("gato", "spa/gato__Sustantivo__1", "podnośnik", false),
        ])
        let lexicon = try await build([SourceFiles.word("casa", glosses: ["dom"])], wikDict: wikDict)
        #expect(meanings("casa", in: lexicon) == ["casa: dom"])
        #expect(meanings("video", in: lexicon) == ["video: wideo, film"])
        #expect(meanings("gato", in: lexicon).isEmpty)
    }

    @Test func fileThatIsNotDictionaryIsRefused() async throws {
        let output = sources.path("es.sqlite")
        let page = try sources.file("page.html", ["<html>", "</html>"])
        let catalog = try sources.catalog()
        await #expect(throws: DictionaryError.damaged) {
            try await DictionaryBuilder.build("es", from: DictionarySources(wiktionary: page), catalog: catalog, to: output)
        }
        let wiktionary = try sources.compressedFile("es.jsonl.gz", SourceFiles.FILLERS)
        await #expect(throws: DictionaryError.damaged) {
            try await DictionaryBuilder.build(
                "es", from: DictionarySources(wiktionary: wiktionary, wikDict: page), catalog: catalog, to: output)
        }
        await #expect(throws: DictionaryError.damaged) {
            try await DictionaryBuilder.build(
                "es", from: DictionarySources(wiktionary: wiktionary, uniMorph: page), catalog: catalog, to: output)
        }
        #expect(!FileManager.default.fileExists(atPath: output.path))
    }

    @Test func dictionaryThatCannotBeSavedIsNotCalledDamaged() async throws {
        let wiktionary = try sources.compressedFile("es.jsonl.gz", SourceFiles.FILLERS)
        let catalog = try sources.catalog()
        await #expect(throws: DictionaryError.notSaved) {
            try await DictionaryBuilder.build(
                "es", from: DictionarySources(wiktionary: wiktionary), catalog: catalog, to: sources.path("missing/es.sqlite"))
        }
    }

    @Test func interruptedDownloadIsRefused() async throws {
        let whole = try sources.compressedFile("whole.gz", SourceFiles.FILLERS)
        let data = try Data(contentsOf: whole)
        let cut = sources.path("cut.gz")
        try data.prefix(data.count / 2).write(to: cut)
        await #expect(throws: DictionaryError.damaged) { try await LineFile.map(cut) { $0.count } }
        #expect(try await LineFile.map(whole) { $0.count }.count == SourceFiles.FILLERS.count)
    }

    @Test func fewWordsAreNotDictionary() async throws {
        let few = try sources.compressedFile("few.gz", [SourceFiles.word("casa", glosses: ["dom"])])
        let catalog = try sources.catalog()
        await #expect(throws: DictionaryError.damaged) {
            try await DictionaryBuilder.build(
                "es", from: DictionarySources(wiktionary: few), catalog: catalog, to: sources.path("es.sqlite"))
        }
    }

    @Test func longLinesStayWhole() async throws {
        let lines = [String(repeating: "a", count: 3 << 20), "b", String(repeating: "c", count: 1 << 20), ""]
        let file = try sources.compressedFile("long.gz", lines)
        #expect(try await LineFile.map(file) { $0.count } == lines.map(\.count).filter { $0 > 0 })
    }
}
