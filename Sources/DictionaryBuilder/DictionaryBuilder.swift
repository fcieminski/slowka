import Foundation
import WordModel

public enum DictionaryBuilder {
    public static func build(
        _ language: String, from sources: DictionarySources, catalog: DictionaryCatalog, to file: URL
    ) async throws {
        let wiktionary = try await Wiktionary(sources.wiktionary) { $0 == language }
        guard let words = wiktionary.languages[language]?.words else { throw DictionaryError.damaged }
        let popularities = try catalog.popularities(of: language)
        let dictionary = DictionaryContents(language: language)
        let wiktionaryImport = WiktionaryImport(words, redirects: try catalog.redirects(), into: dictionary) { key, _ in
            popularities[key] ?? 0
        }
        try await wiktionaryImport.run(sources)
        guard dictionary.entries.count >= MIN_WORDS else { throw DictionaryError.damaged }
        do { try dictionary.write(to: file) } catch is DatabaseError { throw DictionaryError.notSaved }
    }
}

extension WiktionaryImport {
    func run(_ sources: DictionarySources) async throws {
        run()
        dictionary.add(.wiktionary, downloadedOn: try sources.wiktionary.downloadDate)
        if let file = sources.wikDict {
            try WikDict.add(file, to: self)
            dictionary.add(.wikDict, downloadedOn: try file.downloadDate)
        }
        if let file = sources.uniMorph {
            try await UniMorph.add(file, to: self)
            dictionary.add(.uniMorph, downloadedOn: try file.downloadDate)
        }
    }
}
