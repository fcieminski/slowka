import DictionaryBuilder
import Foundation
import Lexicon
import Observation

@Observable
final class DictionaryLibrary {
    private(set) var lexicon: Lexicon
    private(set) var downloading: Set<String> = []

    @ObservationIgnored var download: (URL) async throws -> URL? = DictionarySite.download
    @ObservationIgnored var lexiconChanged: () -> Void = {}
    @ObservationIgnored private let catalog: DictionaryCatalog
    @ObservationIgnored private let builtInFiles: [URL]
    @ObservationIgnored private let folder: URL

    init(resources: URL, folder: URL) throws {
        catalog = try DictionaryCatalog(resources.appending(path: DictionaryCatalog.FILE_NAME))
        builtInFiles = Lexicon.files(in: resources.appending(path: APP_DEFAULTS.DICTIONARY_FOLDER))
        self.folder = folder
        lexicon = try Self.open(builtInFiles, and: folder)
    }

    private static func open(_ builtIn: [URL], and folder: URL) throws -> Lexicon {
        let names = Set(builtIn.map(\.lastPathComponent))
        let downloaded = Lexicon.files(in: folder).filter { !names.contains($0.lastPathComponent) && Lexicon.canRead($0) }
        return try Lexicon(files: builtIn + downloaded)
    }

    var languages: [String] { catalog.languages.map(\.code) }

    func wordCount(of language: String) -> Int { catalog.language(language)?.wordCount ?? 0 }

    func has(_ language: String) -> Bool { lexicon.languages.contains(language) }

    func canAdd(_ language: String) -> Bool { catalog.language(language) != nil }

    func install(_ language: String) async throws {
        guard !has(language) else { return }
        guard let details = catalog.language(language) else { throw DictionaryError.missing }
        downloading.insert(language)
        defer { downloading.remove(language) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let temporary = try FileManager.default.url(
            for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: folder, create: true)
        defer { try? FileManager.default.removeItem(at: temporary) }
        let sources = try await DictionaryDownload(folder: temporary, download: download).sources(of: details)
        let file = file(of: language)
        let built = temporary.appending(path: file.lastPathComponent)
        try await DictionaryBuilder.build(language, from: sources, catalog: catalog, to: built)
        _ = try FileManager.default.replaceItemAt(file, withItemAt: built)
        try reopen()
    }

    func remove(_ language: String) throws {
        let file = file(of: language)
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        try FileManager.default.removeItem(at: file)
        try reopen()
    }

    private func file(of language: String) -> URL {
        folder.appending(path: language).appendingPathExtension(Lexicon.FILE_TYPE)
    }

    private func reopen() throws {
        lexicon = try Self.open(builtInFiles, and: folder)
        lexiconChanged()
    }
}
