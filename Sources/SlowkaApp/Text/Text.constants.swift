import AVFoundation
import Speech
import WordModel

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

extension Voice {
    static let QUALITY_NAMES: [AVSpeechSynthesisVoiceQuality: String] = [
        .enhanced: "lepsza jakość",
        .premium: "najlepsza jakość",
    ]
}
