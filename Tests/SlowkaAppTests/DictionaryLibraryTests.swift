import Capture
import DictionaryBuilder
import Foundation
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct DictionaryLibraryTests {
    private static let VIETNAMESE = Data(
        (["nước": "woda"].merging((0..<600).map { ("từ\($0)", "słowo \($0)") }, uniquingKeysWith: { first, _ in first })
            .map { headword, meaning in
                #"{"word": "\#(headword)", "lang_code": "vi", "senses": [{"glosses": ["\#(meaning)"]}]}"#
            }
            .joined(separator: "\n")).utf8)
    private static let SPANISH = Data(
        (0..<600).map { #"{"word": "palabra\#($0)", "lang_code": "es", "senses": [{"glosses": ["słowo"]}]}"# }
            .joined(separator: "\n").utf8)
    private static let SMALL_FILE = DICTIONARY_ADDRESSES.wiktionary("język wietnamski")

    private let resources = TemporaryFolder()
    private let folder = TemporaryFolder()

    private var downloadedFile: URL { folder.url.appending(path: "dictionaries/vi.sqlite") }

    init() throws { try TestDictionaries.linkUsual(into: resources.url) }

    private func model(site: [URL: Data] = [SMALL_FILE: VIETNAMESE]) throws -> AppModel {
        let model = try AppModel(folder: folder.url, resources: resources.url)
        model.dictionaries.download = { address in
            guard let data = site[address] else { return nil }
            let file = resources.url.appending(path: UUID().uuidString)
            try data.write(to: file)
            return file
        }
        return model
    }

    private func meaning(of text: String, in model: AppModel) throws -> String {
        guard case .word(let word) = try model.builder.build(Selection(text: text)) else { return "" }
        return word.language == "vi" ? word.meaning : ""
    }

    @Test func addedDictionaryIsUsedAlsoAfterRestart() async throws {
        let model = try model()
        #expect(try meaning(of: "nước", in: model).isEmpty)
        await model.addDictionary("vi")
        #expect(model.settings.userLanguages == Languages.USUAL + ["vi"])
        #expect(try meaning(of: "nước", in: model) == "woda")
        #expect(try meaning(of: "nước", in: self.model()) == "woda")
        #expect(model.dictionaries.downloading.isEmpty)
    }

    @Test func onlyDictionaryIsLeftAfterDownload() async throws {
        try await model().addDictionary("vi")
        let files = try FileManager.default.contentsOfDirectory(atPath: downloadedFile.deletingLastPathComponent().path)
        #expect(files == ["vi.sqlite"])
        #expect(try Set(FileManager.default.contentsOfDirectory(atPath: resources.url.path)).count == 2)
    }

    @Test func wholeWiktionaryIsUsedWhenLanguageHasNoOwnFile() async throws {
        let model = try model(site: [DICTIONARY_ADDRESSES.WHOLE_WIKTIONARY: Self.VIETNAMESE])
        await model.addDictionary("vi")
        #expect(try meaning(of: "nước", in: model) == "woda")
    }

    @Test func otherSourcesAddFormsAndWords() async throws {
        let wikDict = resources.url.appending(path: "es-pl.sqlite3")
        try Database(path: wikDict.path).execute(
            """
            CREATE TABLE translation (written_rep, lexentry, sense_num, trans_list, is_good);
            INSERT INTO translation VALUES ('zapatilla', 'spa/zapatilla__Sustantivo__1', 1, 'kapeć', 1);
            """)
        let model = try model(site: [
            DICTIONARY_ADDRESSES.wiktionary("język hiszpański"): Self.SPANISH,
            URL(string: "https://raw.githubusercontent.com/unimorph/spa/master/spa")!: Data("palabra1\tpalabrotas\tN;PL".utf8),
            URL(string: "https://download.wikdict.com/dictionaries/sqlite/2/es-pl.sqlite3")!: try Data(contentsOf: wikDict),
        ])
        await model.addDictionary("es")
        let lexicon = model.dictionaries.lexicon
        #expect(lexicon.entries(for: "palabrotas", language: "es").map(\.headword) == ["palabra1"])
        #expect(lexicon.entries(for: "zapatilla", language: "es").map(\.senses) == [["kapeć"]])
    }

    @Test func otherSourcesAreAskedOnlyForTheirLanguages() {
        #expect(DICTIONARY_ADDRESSES.uniMorph("vi") == nil)
        #expect(DICTIONARY_ADDRESSES.wikDict("vi") == nil)
    }

    @Test(arguments: [
        ("język hiszpański", "j%C4%99zyk%20hiszpa%C5%84ski/kaikki.org-dictionary-j%C4%99zykhiszpa%C5%84ski.jsonl.gz"),
        (
            "język norweski (bokmål)",
            "j%C4%99zyk%20norweski%20(bokm%C3%A5l)/kaikki.org-dictionary-j%C4%99zyknorweskibokm%C3%A5l.jsonl.gz"
        ),
        ("sanskryt", "sanskryt/kaikki.org-dictionary-sanskryt.jsonl.gz"),
    ])
    func addressOfWiktionary(nameOfLanguage: String, expected: String) {
        #expect(DICTIONARY_ADDRESSES.wiktionary(nameOfLanguage).absoluteString == "https://kaikki.org/plwiktionary/" + expected)
    }

    @Test func removedDictionaryLeavesSavedWords() async throws {
        let model = try model()
        await model.addDictionary("vi")
        model.add(Word(language: "vi", headword: "nước", meaning: "woda"))
        model.removeDictionary("vi")
        #expect(model.settings.userLanguages == Languages.USUAL)
        #expect(!model.dictionaries.has("vi"))
        #expect(!FileManager.default.fileExists(atPath: downloadedFile.path))
        #expect(model.words.map(\.headword) == ["nước"])
    }

    @Test func downloadedFileThatIsNotDictionaryIsRefused() async throws {
        let model = try model(site: [Self.SMALL_FILE: Data("To nie jest słownik.".utf8)])
        let failures = FailureLog(of: model)
        await model.addDictionary("vi")
        #expect(failures.messages == ["Wietnamski: " + DictionaryError.damaged.localizedDescription])
        #expect(model.settings.userLanguages == Languages.USUAL)
        #expect(!FileManager.default.fileExists(atPath: downloadedFile.path))
    }

    @Test func failedDownloadIsReportedAndCanBeRepeated() async throws {
        let model = try model()
        let working = model.dictionaries.download
        let failures = FailureLog(of: model)
        model.dictionaries.download = { _ in throw DictionaryError.unreachable }
        await model.addDictionary("vi")
        #expect(failures.messages == ["Wietnamski: " + DictionaryError.unreachable.localizedDescription])
        #expect(model.settings.userLanguages == Languages.USUAL)
        #expect(model.dictionaries.downloading.isEmpty)
        model.dictionaries.download = working
        await model.addDictionary("vi")
        #expect(model.dictionaries.has("vi"))
    }

    @Test func languageWithoutDictionaryCannotBeAdded() async throws {
        let model = try model()
        let failures = FailureLog(of: model)
        #expect(!model.dictionaries.canAdd("ml"))
        #expect(model.dictionaries.canAdd("vi"))
        #expect(model.dictionaries.canAdd("pl"))
        await model.addDictionary("ml")
        #expect(failures.messages == ["Malajalam: " + DictionaryError.missing.localizedDescription])
        model.settings.userLanguages.append("ml")
        #expect(try self.model().startNotice == nil)
    }

    @Test func missingDictionaryIsReportedAtStart() async throws {
        let first = try model()
        #expect(first.startNotice == nil)
        first.settings.userLanguages.append("vi")
        guard case .failure(let message) = try model().startNotice else {
            Issue.record("no message about the dictionary")
            return
        }
        #expect(message.contains("wietnamski"))
        await first.addDictionary("vi")
        #expect(try meaning(of: "nước", in: first) == "woda")
        #expect(try model().startNotice == nil)
    }

    @Test func builtInDictionaryNeedsNoInternet() async throws {
        let model = try model(site: [:])
        model.removeDictionary("pl")
        #expect(model.settings.userLanguages == ["ja", "en"])
        #expect(!model.hasDictionary("pl"))
        await model.addDictionary("pl")
        #expect(model.settings.userLanguages == ["ja", "en", "pl"])
    }

    @Test func dictionaryFromAnotherVersionCanBeDownloadedAgain() async throws {
        try FileManager.default.createDirectory(
            at: downloadedFile.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Database(path: downloadedFile.path).execute("PRAGMA user_version = 2")
        let model = try model()
        #expect(!model.dictionaries.has("vi"))
        await model.addDictionary("vi")
        #expect(try meaning(of: "nước", in: model) == "woda")
    }

    @Test func damagedDictionaryIsReportedAtStart() async throws {
        try await model().addDictionary("vi")
        let size = try #require(try downloadedFile.resourceValues(forKeys: [.fileSizeKey]).fileSize)
        let file = try FileHandle(forWritingTo: downloadedFile)
        try file.seek(toOffset: UInt64(size / 4))
        try file.write(contentsOf: Data(count: size - size / 4))
        try file.close()
        let model = try model()
        #expect(!model.dictionaries.has("vi"))
        #expect(model.startNotice != nil)
    }

    @Test func dictionaryBuiltIntoNewerAppReplacesDownloadedOne() async throws {
        try await model().addDictionary("vi")
        #expect(try model().dictionaries.lexicon.contains("từ599", language: "vi"))
        try TestDictionaries.link(dictionary: "vi", into: resources.url)
        let updated = try model()
        #expect(updated.dictionaries.has("vi"))
        #expect(!updated.dictionaries.lexicon.contains("từ599", language: "vi"))
    }
}
