import Foundation

public enum Languages {
    public static func name(_ code: String) -> String {
        LOCALES.POLISH.localizedString(forLanguageCode: code) ?? code
    }
}
