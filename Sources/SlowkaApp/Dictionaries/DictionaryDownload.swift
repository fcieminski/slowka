import DictionaryBuilder
import Foundation

struct DictionaryDownload {
    let folder: URL
    let download: (URL) async throws -> URL?

    func sources(of language: DictionaryLanguage) async throws -> DictionarySources {
        guard let wiktionary = try await wiktionary(language) else { throw DictionaryError.missing }
        return DictionarySources(
            wiktionary: wiktionary, uniMorph: try await save(DICTIONARY_ADDRESSES.uniMorph(language.code)),
            wikDict: try await save(DICTIONARY_ADDRESSES.wikDict(language.code)))
    }

    private func wiktionary(_ language: DictionaryLanguage) async throws -> URL? {
        if let file = try await save(DICTIONARY_ADDRESSES.wiktionary(language.nameInWiktionary)) { return file }
        return try await save(DICTIONARY_ADDRESSES.WHOLE_WIKTIONARY)
    }

    private func save(_ address: URL?) async throws -> URL? {
        guard let address, let file = try await download(address) else { return nil }
        let saved = folder.appending(path: address.lastPathComponent)
        try FileManager.default.moveItem(at: file, to: saved)
        return saved
    }
}
