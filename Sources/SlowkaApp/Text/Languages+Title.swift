import Foundation
import WordModel

extension Languages {
    static func names(_ codes: [String]) -> String {
        codes.map(name).formatted(.list(type: .and).locale(LOCALES.POLISH))
    }

    static func sortedByName(_ codes: some Sequence<String>) -> [String] {
        codes.sorted { name($0).compare(name($1), locale: LOCALES.POLISH) == .orderedAscending }
    }

    static func title(_ code: String) -> String { name(code).capitalizedFirst }

    static func nativeName(_ code: String) -> String {
        Locale(identifier: code).localizedString(forLanguageCode: code) ?? name(code)
    }
}
