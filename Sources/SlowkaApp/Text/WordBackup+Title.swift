import WordStore

extension WordBackup {
    var title: String { DayText.dayAndTime(savedAt).capitalizedFirst }
    var summary: String { "\(title), \(PolishCount.words(wordCount))" }
}
