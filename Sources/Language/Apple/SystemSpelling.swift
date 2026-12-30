import AppKit

enum SystemSpelling {
    static func languages(accepting word: String, among languages: [String]) -> [String] {
        if Thread.isMainThread { return MainActor.assumeIsolated { check(word, languages) } }
        return DispatchQueue.main.sync { MainActor.assumeIsolated { check(word, languages) } }
    }

    @MainActor private static func check(_ word: String, _ languages: [String]) -> [String] {
        let checker = NSSpellChecker.shared
        return languages.filter { language in
            checker.availableLanguages.contains(language)
                && checker.checkSpelling(
                    of: word, startingAt: 0, language: language, wrap: false, inSpellDocumentWithTag: 0, wordCount: nil
                ).location == NSNotFound
        }
    }
}
