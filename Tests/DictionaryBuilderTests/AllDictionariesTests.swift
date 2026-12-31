import Foundation
import Lexicon
import Testing
import WordModel

@testable import DictionaryBuilder

struct AllDictionariesTests {
    private let sources = SourceFiles()

    private var resources: URL { sources.path("resources") }

    private func build() async throws -> [DictionaryLanguage] {
        let translations = [("es", "casa"), ("en", "house"), ("en", "home")]
        let words = [
            SourceFiles.word("dom", language: "pl", glosses: ["budynek"], translations: translations),
            SourceFiles.word("ognisko", language: "pl", glosses: ["ogień"], translations: translations),
            SourceFiles.word("casa", glosses: ["dom"]), SourceFiles.word("kasa", language: "eo", glosses: ["za mało słów"]),
            SourceFiles.redirect(from: "caza", to: "casa"),
        ]
        _ = try sources.compressedFile(
            "sources/wiktionary/raw-wiktextract-data.jsonl.gz",
            words + SourceFiles.fillers(language: "pl") + SourceFiles.FILLERS)
        _ = try sources.file("sources/unimorph/spa", ["casa\tcasonas\tN;PL"])
        _ = try sources.wikDict([("video", "spa/video__Sustantivo__1", "wideo", true)], in: "sources/wikdict")
        return try await AllDictionaries.build(from: SourceFolder(sources.path("sources")), to: resources)
    }

    @Test func everyBigLanguageGetsFileAndPlaceInCatalog() async throws {
        let built = try await build()
        #expect(built.map(\.code) == ["es", "pl"])
        #expect(AllDictionaries.areBuilt(in: resources))
        let catalog = try DictionaryCatalog(resources.appending(path: DictionaryCatalog.FILE_NAME))
        #expect(catalog.languages == built)
        #expect(catalog.language("es")?.nameInWiktionary == "język es")
        #expect(try catalog.redirects().map(\.title) == ["caza"])
        #expect(try FileManager.default.contentsOfDirectory(atPath: resources.path).count == 2)
    }

    @Test func translationIsMorePopularWhenMeaningAgrees() async throws {
        _ = try await build()
        let catalog = try DictionaryCatalog(resources.appending(path: DictionaryCatalog.FILE_NAME))
        #expect(try catalog.popularities(of: "es") == [WordKey(headword: "casa", label: "rzeczownik"): 4])
    }

    @Test(arguments: ["casonas", "video", "caza"])
    func everySourceIsUsed(text: String) async throws {
        _ = try await build()
        let lexicon = try Lexicon(folder: resources.appending(path: "dictionaries"))
        #expect(!lexicon.entries(for: text, language: "es").isEmpty)
    }

    @Test func missingOrDamagedDictionaryIsBuiltAgain() async throws {
        _ = try await build()
        let spanish = resources.appending(path: "dictionaries/es.sqlite")
        let file = try FileHandle(forWritingTo: spanish)
        let size = try file.seekToEnd()
        try file.seek(toOffset: size / 4)
        try file.write(contentsOf: Data(count: Int(size - size / 4)))
        try file.close()
        #expect(!AllDictionaries.areBuilt(in: resources))
        try FileManager.default.removeItem(at: spanish)
        #expect(!AllDictionaries.areBuilt(in: resources))
    }

    @Test func folderWithoutDictionariesIsNotBuilt() { #expect(!AllDictionaries.areBuilt(in: resources)) }

    @Test func missingFilesAreNamed() async throws {
        let missing = SourceFolder(sources.path("sources")).missingFiles
        #expect(missing.count == 12)
        #expect(missing.contains { $0.hasSuffix("/wiktionary/raw-wiktextract-data.jsonl.gz") })
        _ = try await build()
        let left = SourceFolder(sources.path("sources")).missingFiles
        #expect(left.count == 9)
        #expect(!left.contains { $0.hasSuffix("/unimorph/spa") || $0.hasSuffix("/wikdict/es-pl.sqlite3") })
    }

    @Test(arguments: [(0, false), (31, true), (32, false)])
    func partOfMazurekIsNoticed(fileCount: Int, isPart: Bool) throws {
        for number in 0..<fileCount { _ = try sources.file("sources/mazurek/word2.xml_\(number)", []) }
        #expect(SourceFolder(sources.path("sources")).hasPartOfMazurek == isPart)
    }
}
