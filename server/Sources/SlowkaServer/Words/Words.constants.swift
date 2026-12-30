import Foundation
import WordModel

enum WORD_LIMITS {
    static let SHORT_TEXT = 200
    static let SENTENCE = 600
    static let MEANING = 5000
    static let LIST_IN_BYTES = 20 * 1024 * 1024
    static let CODE_POINTS_PER_CHARACTER = 3
    static let MARKS_ON_LETTER = 30
    static let FIELDS: [(WritableKeyPath<Word, String> & Sendable, Int)] = [
        (\.headword, SHORT_TEXT), (\.reading, SHORT_TEXT), (\.surface, SHORT_TEXT), (\.partOfSpeech, SHORT_TEXT),
        (\.sentence, SENTENCE), (\.meaning, MEANING),
    ]
    static let TEXTS = FIELDS.map(\.0) + [\.language, \.origin]
}

extension WordLookup {
    static let LANGUAGES = [LANGUAGE_CODES.JAPANESE, LANGUAGE_CODES.ENGLISH]
    static let MAX_OTHER_ENTRIES = 6
}

enum WORDS_FILE {
    static let DAY = Date.ISO8601FormatStyle(timeZone: .current).year().month().day()
    static let TYPE = "text/csv; charset=utf-8"
    static let ATTACHMENT = "attachment; filename=\"slowka.csv\""
    static let BYTE_ORDER_MARK = "\u{FEFF}"
    static let SEPARATOR = ";"
    static let LINE_END = "\r\n"
    static let COLUMNS: [WordsFileColumn] = [
        WordsFileColumn(title: "Słowo") { $0.headword },
        WordsFileColumn(title: "Czytanie") { $0.reading },
        WordsFileColumn(title: "Znaczenie") { $0.meaning },
        WordsFileColumn(title: "Zdanie") { $0.sentence },
        WordsFileColumn(title: "Część mowy") { $0.partOfSpeech },
        WordsFileColumn(title: "Język") { $0.language },
        WordsFileColumn(title: "Umiem") { $0.isLearned ? "tak" : "nie" },
        WordsFileColumn(title: "Dodano") { $0.createdAt.formatted(DAY) },
    ]
}
