import AVFoundation
import Speech
import WordModel
import WordStore

extension DayText {
    static let FORMATTER: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = LOCALES.POLISH
        formatter.dateStyle = .long
        formatter.doesRelativeDateFormatting = true
        formatter.formattingContext = .middleOfSentence
        return formatter
    }()
}

extension WordBackup {
    enum TEXTS {
        static let ORIGINS: [Kind: String] = [
            .beforeRestore: "stan sprzed przywracania",
            .beforeSync: "stan sprzed połączenia z serwerem",
        ]
    }
}

extension Voice {
    static let QUALITY_NAMES: [AVSpeechSynthesisVoiceQuality: String] = [
        .enhanced: "lepsza jakość",
        .premium: "najlepsza jakość",
    ]
}
