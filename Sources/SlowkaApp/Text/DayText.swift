import Foundation

enum DayText {
    static func day(_ date: Date) -> String { FORMATTER.string(from: date) }

    static func dayAndTime(_ date: Date) -> String {
        day(date) + ", " + date.formatted(date: .omitted, time: .shortened)
    }
}
