import Foundation
import WordModel

struct MazurekWord: Sendable {
    let writings: [Mazurek.Writing]
    let readings: [Mazurek.Reading]
    let senses: [String]
    let label: String
    let partsOfSpeech: [String]
    let isUsuallyKana: Bool
    let isCommon: Bool
    let priority: Int
    let isFromCounters: Bool

    var mainReading: String { readings[0].text }
    var headword: String { writings.first?.text ?? mainReading }
    var isShownInKana: Bool { isUsuallyKana || writings.isEmpty }
    var isAffix: Bool { Mazurek.AFFIXES.contains(mainLabel) }
    var isBound: Bool { isAffix || Mazurek.AUXILIARIES.contains(mainLabel) }
    var isInLessons: Bool { priority < Mazurek.FIRST_PRIORITY_OUTSIDE_LESSONS }

    private var mainLabel: String { label.components(separatedBy: Mazurek.LABEL_SEPARATOR)[0] }

    func isNumberWord(_ text: String) -> Bool {
        guard isInLessons, let writing = writings.first?.text, writing.unicodeScalars.first.map(Mazurek.isDigit) == true else {
            return false
        }
        let counted = Mazurek.NUMBER.replaceAll(in: writing)
        return !counted.isEmpty && Mazurek.NUMBER.replaceAll(in: text) == counted
            && !Mazurek.NOT_NUMBER_WORDS.contains(text)
    }

    var lesson: Int {
        let outside = Mazurek.FIRST_PRIORITY_OUTSIDE_LESSONS
        let lesson = partsOfSpeech.contains(Mazurek.PARTICLE) ? 0 : min(priority, outside)
        if isAffix, !isShownInKana { return max(lesson, outside - 1) }
        let isCounterFromList = isFromCounters && !isAffix && partsOfSpeech.contains(Mazurek.COUNTER)
        return isCounterFromList ? outside : lesson
    }

    func reading(of writing: Mazurek.Writing) -> String {
        readings.first { $0.fits(writing.text) }?.text ?? mainReading
    }
}
