import Foundation

enum FileStamp {
    static func day(_ date: Date) -> String { date.formatted(STYLE.year().month().day()) }
    static func dayAndTime(_ date: Date) -> String {
        day(date) + "-" + date.formatted(STYLE.time(includingFractionalSeconds: false))
    }
}
