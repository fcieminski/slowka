import Lexicon

struct WordLookups: Sendable {
    let lexicon: Lexicon
    let dictionaries: ChosenDictionaries

    func lookup(for accountID: String) throws -> WordLookup {
        WordLookup(lexicon: lexicon, languages: try dictionaries.languages(of: accountID))
    }
}
