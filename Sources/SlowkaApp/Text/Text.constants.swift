import Foundation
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
