import Foundation
import Testing

@testable import SlowkaApp

struct TextTests {
    @Test(arguments: [
        (0, "0 słów"), (1, "1 słowo"), (2, "2 słowa"), (5, "5 słów"), (12, "12 słów"), (22, "22 słowa"), (25, "25 słów"),
        (112, "112 słów"),
    ])
    func wordCountHasPolishForm(count: Int, expected: String) {
        #expect(PolishCount.words(count) == expected)
    }

    @Test func dayIsWrittenInPolish() throws {
        let yesterday = try #require(Calendar.current.date(byAdding: .day, value: -1, to: Date()))
        #expect(DayText.day(yesterday) == "wczoraj")
        #expect(DayText.dayAndTime(yesterday).hasPrefix("wczoraj, "))
        let autumnDay = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 9, day: 21))
        #expect(DayText.day(try #require(autumnDay)) == "21 września 2026")
    }
}
