import Foundation
import WordModel

extension Languages {
    static func title(_ code: String) -> String { name(code).capitalizedFirst }

    static func nativeName(_ code: String) -> String {
        Locale(identifier: code).localizedString(forLanguageCode: code) ?? name(code)
    }
}
