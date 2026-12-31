import Foundation
import WordModel

enum Mazurek {
    static func add(_ files: [URL], to dictionary: DictionaryContents) async throws {
        let words = try await withThrowingTaskGroup(of: (Int, [MazurekWord]).self) { group in
            for (index, file) in files.enumerated() {
                group.addTask { (index, try XMLPartReader.read(file, "entry", MazurekWord.init)) }
            }
            return try await group.reduce(into: []) { $0.append($1) }.sorted { $0.0 < $1.0 }.flatMap(\.1)
        }
        for word in words { add(word, to: dictionary) }
        dictionary.add(.mazurek, downloadedOn: try files[0].downloadDate)
    }

    static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
        [.decimal, .digit].contains(scalar.properties.numericType)
    }

    private static func add(_ word: MazurekWord, to dictionary: DictionaryContents) {
        let entry = dictionary.addEntry(
            WordKey(headword: word.headword, label: word.label),
            reading: word.writings.isEmpty ? "" : Script.hiragana(word.mainReading), jmdictNames: word.partsOfSpeech,
            source: .mazurek, senses: word.senses,
            priority: word.isAffix ? DictionaryContents.LOWEST_PRIORITY : word.priority)
        for (index, writing) in word.writings.enumerated() {
            add(writing, of: word, isMain: index == 0, entry, to: dictionary)
        }
        for (index, reading) in word.readings.enumerated() {
            add(reading, of: word, isMain: index == 0, entry, to: dictionary)
        }
    }

    private static func add(
        _ writing: Writing, of word: MazurekWord, isMain: Bool, _ entry: Int, to dictionary: DictionaryContents
    ) {
        let reading = word.reading(of: writing)
        let isTextbookReading = word.isInLessons && TEXTBOOK_READINGS[writing.text] == Script.hiragana(reading)
        let isFirst = isTextbookReading || word.isNumberWord(writing.text)
        let doubts = [!isMain, !word.isCommon, word.isAffix, writing.marks.isDisjoint(with: MAIN_MARKS), word.isShownInKana]
        let order = doubts.map { $0 && !isFirst ? 1 : 0 } + [word.priority, frequency(writing.marks)]
        guard writing.notes.isDisjoint(with: SEARCH_ONLY) else {
            dictionary.addForm(writing.text, of: entry, order: order)
            return
        }
        dictionary.addForm(
            writing.text, of: entry, order: order, headword: isMain ? nil : writing.text,
            reading: reading == word.mainReading ? nil : Script.hiragana(reading))
    }

    private static func add(
        _ reading: Reading, of word: MazurekWord, isMain: Bool, _ entry: Int, to dictionary: DictionaryContents
    ) {
        let isNumber = word.isNumberWord(word.headword)
        let order = [
            word.isCommon || isNumber ? 0 : 1,
            !reading.marks.isEmpty || isNumber ? 0 : 1,
            isMain ? word.lesson : FIRST_PRIORITY_OUTSIDE_LESSONS,
            word.isShownInKana ? 0 : 1,
            word.isBound ? 1 : 0,
            word.priority,
            frequency(reading.marks),
        ]
        let shown = reading.notes.isDisjoint(with: SEARCH_ONLY) ? reading.text : word.mainReading
        if word.isShownInKana || reading.isWithoutKanji {
            dictionary.addForm(reading.text, of: entry, order: order, headword: shown, reading: "")
        } else {
            dictionary.addForm(
                reading.text, of: entry, order: order, headword: reading.onlyFor.first,
                reading: shown == word.mainReading ? nil : Script.hiragana(shown))
        }
    }

    private static func frequency(_ marks: Set<String>) -> Int {
        marks.filter { $0.hasPrefix(FREQUENCY_MARK) }.compactMap { Int($0.dropFirst(FREQUENCY_MARK.count)) }.min()
            ?? UNKNOWN_FREQUENCY
    }
}
