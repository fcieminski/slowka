import Hummingbird
import WordModel

struct ChosenDictionaries: Sendable {
    let store: AccountStore
    let available: Set<String>

    func languages(of accountID: String) throws -> [String] { usable(try store.languages(of: accountID)) }

    func add(_ language: String, to accountID: String) throws {
        guard available.contains(language) else {
            throw HTTPError(.unprocessableContent, message: MESSAGES.UNKNOWN_LANGUAGE)
        }
        try store.changeLanguages(of: accountID) { (usable($0) + [language]).unique { $0 } }
    }

    func remove(_ language: String, from accountID: String) throws {
        try store.changeLanguages(of: accountID) { saved in
            let left = usable(saved).filter { $0 != language }
            guard !left.isEmpty else { throw HTTPError(.unprocessableContent, message: MESSAGES.LAST_DICTIONARY) }
            return left
        }
    }

    private func usable(_ saved: [String]) -> [String] {
        let known = saved.filter(available.contains)
        return known.isEmpty ? Languages.USUAL : known
    }
}
