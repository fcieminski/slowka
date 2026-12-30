import Foundation

public enum LOCALES {
    public static let POLISH = Locale(identifier: "pl_PL")
}

public enum LANGUAGE_CODES {
    public static let JAPANESE = "ja"
    public static let CHINESE = "zh"
    public static let KOREAN = "ko"
    public static let ENGLISH = "en"
    public static let POLISH = "pl"
}

public enum PART_OF_SPEECH {
    public static let NOUN = "rzeczownik"
    public static let NAME = "nazwa własna"
    public static let ACRONYM = "skrótowiec"
    public static let ABBREVIATION = "skrót"
    public static let PRONOUN = "zaimek"
    public static let VERB = "czasownik"
    public static let PHRASAL_VERB = "czasownik frazowy"
    public static let PARTICIPLE = "imiesłów"
    public static let ADJECTIVE = "przymiotnik"
    public static let I_ADJECTIVE = "przymiotnik na い"
    public static let PRENOMINAL = "określenie rzeczownika"
    public static let NUMERAL = "liczebnik"
    public static let DETERMINER = "określnik"
    public static let ARTICLES = ["przedimek", "rodzajnik"]
    public static let ADVERB = "przysłówek"
    public static let CONJUNCTION = "spójnik"
    public static let INTERJECTION = "wykrzyknik"
    public static let PARTICLE = "partykuła"
    public static let PREPOSITION = "przyimek"
}

extension Languages {
    public static let ALL: [String] = [
        "am", "ar", "bg", "bn", "bo", "ca", "cs", "da", "de", "el", "en", "es", "fa", "fi", "fr", "gu", "he", "hi", "hr", "hu",
        "hy", "id", "is", "it", "ja", "ka", "kk", "km", "kn", "ko", "lo", "ml", "mn", "mr", "ms", "my", "nb", "nl", "or", "pa",
        "pl", "pt", "ro", "ru", "si", "sk", "sv", "ta", "te", "th", "tr", "uk", "ur", "vi", "zh",
    ]
}

extension Word {
    public static let TEXT_FIELDS: [WordField] = [
        WordField(\.language), WordField(\.headword), WordField(\.reading), WordField(\.surface), WordField(\.partOfSpeech),
        WordField(\.meaning), WordField(\.meaningSource), WordField(\.sentence), WordField(\.origin), WordField(\.spokenForm),
    ]
}
