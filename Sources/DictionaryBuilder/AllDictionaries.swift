import Foundation
import Lexicon
import WordModel

public enum AllDictionaries {
    public static func areBuilt(in resources: URL) -> Bool {
        guard let catalog = try? DictionaryCatalog(catalog(in: resources)) else { return false }
        let folder = resources.appending(path: FOLDER)
        return catalog.languages.allSatisfy { Lexicon.canRead(file(of: $0.code, in: folder)) }
    }

    public static func build(from sources: SourceFolder, to resources: URL) async throws -> [DictionaryLanguage] {
        let files = FileManager.default
        let unfinished = resources.appending(path: UNFINISHED_FOLDER)
        try? files.removeItem(at: unfinished)
        defer { try? files.removeItem(at: unfinished) }
        try files.createDirectory(at: unfinished.appending(path: FOLDER), withIntermediateDirectories: true)
        let wiktionary = try await Wiktionary(sources.wiktionary)
        let built = try await buildLanguages(of: wiktionary, sources, to: unfinished.appending(path: FOLDER))
        try DictionaryCatalog.write(built, redirects: wiktionary.redirects, to: catalog(in: unfinished))
        for name in [FOLDER, DictionaryCatalog.FILE_NAME] {
            try? files.removeItem(at: resources.appending(path: name))
            try files.moveItem(at: unfinished.appending(path: name), to: resources.appending(path: name))
        }
        return built.map(\.language)
    }

    private static func catalog(in resources: URL) -> URL { resources.appending(path: DictionaryCatalog.FILE_NAME) }

    private static func file(of language: String, in folder: URL) -> URL {
        folder.appending(path: language).appendingPathExtension(Lexicon.FILE_TYPE)
    }

    private static func buildLanguages(
        of wiktionary: Wiktionary, _ sources: SourceFolder, to folder: URL
    ) async throws -> [BuiltDictionary] {
        try await withThrowingTaskGroup(of: BuiltDictionary?.self) { group in
            for language in wiktionary.languages.keys {
                group.addTask { try await build(language, wiktionary, sources, to: folder) }
            }
            return try await group.reduce(into: []) { built, dictionary in dictionary.map { built.append($0) } }
                .sorted { $0.language.code < $1.language.code }
        }
    }

    private static func build(
        _ language: String, _ wiktionary: Wiktionary, _ sources: SourceFolder, to folder: URL
    ) async throws -> BuiltDictionary? {
        let found = wiktionary.languages[language]!
        let dictionary = DictionaryContents(language: language)
        if language == LANGUAGE_CODES.JAPANESE, sources.hasMazurek {
            try await Mazurek.add(sources.mazurek, to: dictionary)
        }
        let wiktionaryImport = WiktionaryImport(found.words, redirects: wiktionary.redirects, into: dictionary) {
            wiktionary.languagesWithTranslation(of: $0, in: language, senses: $1)
        }
        try await wiktionaryImport.run(sources.files(of: language))
        guard dictionary.entries.count >= DictionaryBuilder.MIN_WORDS else { return nil }
        try dictionary.write(to: file(of: language, in: folder))
        let isDownloaded = !Languages.USUAL.contains(language)
        return BuiltDictionary(
            language: DictionaryLanguage(
                code: language, nameInWiktionary: found.name, wordCount: dictionary.entries.count),
            popularities: isDownloaded ? wiktionaryImport.popularities.filter { $0.value > 0 } : [:])
    }
}

extension Wiktionary {
    fileprivate func languagesWithTranslation(of key: WordKey, in language: String, senses: [String]) -> Int {
        guard let found = translations[ForeignWord(language: language, text: key.headword)] else { return 0 }
        let words = senses.joined(separator: " ").lowercased().split { !($0.isLetter || $0.isNumber) }
        let meaning = " \(words.joined(separator: " ")) "
        return found.map { translation in
            let isInMeaning = meaning.contains(" \(translation.word.lowercased()) ")
            let isSamePartOfSpeech = translation.label == key.label
            return translation.languageCount * [isInMeaning, isSamePartOfSpeech].count { $0 }
        }.max()!
    }
}
