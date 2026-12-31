import Foundation
import WordModel

nonisolated enum PICTURES {
    static let FOLDER = ProcessInfo.processInfo.environment["SLOWKA_PICTURES"].map { URL(filePath: $0) }
    static let HOW_TO_DRAW = "Set SLOWKA_PICTURES to the folder for the pictures"
    static let MAIN_WINDOW_SIZE = CGSize(width: 960, height: 660)
    static let SENTENCES_SIZE = CGSize(width: 460, height: 620)
    static let SETTINGS_SIZE = CGSize(width: 560, height: 560)
    static let TIME_TO_DRAW = Duration.milliseconds(500)
}

enum SAMPLE_WORDS {
    private static let MINUTE: TimeInterval = 60
    private static let DAY: TimeInterval = 86_400

    static let JAPANESE = Word(
        language: "ja",
        headword: "見つける",
        reading: "みつける",
        surface: "見つけました",
        partOfSpeech: "czasownik",
        meaning: "znaleźć, odnaleźć\nodkryć, zauważyć\nprzywyknąć do widoku",
        meaningSource: .dictionary,
        sentence: "駅の近くで新しいレストランを見つけました。",
        origin: "Chrome")
    static let ENGLISH = Word(
        language: "en",
        headword: "thorough",
        partOfSpeech: "przymiotnik",
        meaning: "dokładny, gruntowny\nszczegółowy",
        meaningSource: .dictionary,
        sentence: "She did a thorough review of the plan.",
        origin: "Podgląd")
    static let TRANSLATED_BY_MACHINE = Word(
        language: "de", headword: "Zusammenhang", meaning: "związek", meaningSource: .machineTranslation)
    static let LONG = Word(
        language: "en", headword: "take something into consideration", meaning: "brać coś pod uwagę", meaningSource: .dictionary)

    static let WITHOUT_DICTIONARY = Word(
        language: "es", headword: "madrugada", sentence: "Nos levantamos de madrugada para ver el mar.", origin: "Chrome")
    static let ALL = [
        JAPANESE,
        Word(
            language: "ja",
            headword: "図書館",
            reading: "としょかん",
            partOfSpeech: "rzeczownik",
            meaning: "biblioteka",
            meaningSource: .dictionary,
            sentence: "昨日、図書館で本を借りました。",
            createdAt: Date(timeIntervalSinceNow: -MINUTE)),
        Word(
            language: "ja",
            headword: "お金持ち",
            reading: "おかねもち",
            partOfSpeech: "rzeczownik",
            meaning: "bogacz, człowiek zamożny",
            meaningSource: .dictionary,
            createdAt: Date(timeIntervalSinceNow: -DAY)),
        Word(
            language: "ja",
            headword: "天気",
            reading: "てんき",
            meaning: "pogoda",
            meaningSource: .dictionary,
            needsReview: true,
            createdAt: Date(timeIntervalSinceNow: -4 * DAY)),
        ENGLISH,
        Word(language: "en", headword: "give up", surface: "gave up", meaning: "poddać się", meaningSource: .dictionary),
        TRANSLATED_BY_MACHINE,
        LONG,
    ]

    static let TWO_SENTENCES = "駅の近くで新しいレストランを見つけました。とても美味しかったので、来週もう一度行きます。"
}
