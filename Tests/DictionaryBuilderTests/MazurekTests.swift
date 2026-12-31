import Foundation
import Lexicon
import Testing

@testable import DictionaryBuilder

struct MazurekTests {
    private let sources = SourceFiles()

    private func lexicon(_ entries: String...) async throws -> Lexicon {
        let file = try sources.file("word2.xml_1", ["<JMdict>"] + entries + ["</JMdict>"])
        let dictionary = DictionaryContents(language: "ja")
        try await Mazurek.add([file], to: dictionary)
        let output = sources.path("ja.sqlite")
        try dictionary.write(to: output)
        return try Lexicon(files: [output])
    }

    private func entry(_ writing: String, _ reading: String, _ glosses: String..., priority: Int) -> String {
        let glosses = glosses.map { #"<gloss xml:lang="pol">\#($0)</gloss>"# }.joined()
        return """
            <entry><k_ele><keb>\(writing)</keb></k_ele><r_ele><reb>\(reading)</reb></r_ele>
            <sense><pos>noun (common) (futsuumeishi)</pos><gloss xml:lang="eng">other</gloss>\(glosses)</sense>
            <misc><attributeList type="PRIORITY" value="\(priority)"/></misc></entry>
            """
    }

    @Test func polishMeaningsAreRead() async throws {
        let found = try await lexicon(entry("図書館", "としょかん", "biblioteka", "czytelnia", priority: 5))
            .entries(for: "図書館", language: "ja")
        #expect(found.map(\.reading) == ["としょかん"])
        #expect(found.map(\.senses) == [["biblioteka, czytelnia"]])
        #expect(found.map(\.partOfSpeech) == ["rzeczownik"])
    }

    @Test func wordFromEarlierLessonIsFirst() async throws {
        let found = try await lexicon(
            entry("飴", "あめ", "cukierek", priority: 30), entry("雨", "あめ", "deszcz", priority: 3)
        ).entries(for: "あめ", language: "ja")
        #expect(found.map(\.headword) == ["雨", "飴"])
    }

    @Test func readingFromTextbookIsFirst() async throws {
        let found = try await lexicon(entry("眼", "まなこ", "oko", priority: 3), entry("眼", "め", "oko", priority: 30))
            .entries(for: "眼", language: "ja")
        #expect(found.map(\.reading) == ["め", "まなこ"])
    }

    @Test func entryWithoutPolishMeaningIsLeftOut() async throws {
        let found = try await lexicon(entry("謎", "なぞ", "???", priority: 5), entry("雨", "あめ", "deszcz", priority: 3))
        #expect(found.entries(for: "謎", language: "ja").isEmpty)
        #expect(found.entries(for: "雨", language: "ja").count == 1)
    }

    @Test func damagedFileIsRefused() async throws {
        let file = try sources.file("word2.xml_1", ["<JMdict><entry>"])
        await #expect(throws: DictionaryError.damaged) { try await Mazurek.add([file], to: DictionaryContents(language: "ja")) }
    }
}
