import Foundation
import Translation

enum MachineTranslator {
    static func isInstalled(_ language: String) async -> Bool {
        await LanguageAvailability().status(from: Locale.Language(identifier: language), to: TARGET) == .installed
    }

    static func translateIfInstalled(_ text: String, from language: String) async -> String? {
        guard language != TARGET.minimalIdentifier, await isInstalled(language) else { return nil }
        let session = TranslationSession(installedSource: Locale.Language(identifier: language), target: TARGET)
        return try? await session.translate(text).targetText
    }
}
