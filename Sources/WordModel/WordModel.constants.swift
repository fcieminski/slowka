import Foundation

public enum APP {
    public static let NAME = "Kotobako"
}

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
    public static let USUAL = [LANGUAGE_CODES.JAPANESE, LANGUAGE_CODES.ENGLISH, LANGUAGE_CODES.POLISH]

    public static let ALL: [String] = [
        "af", "am", "ar", "az", "ba", "be", "bg", "bn", "bo", "br", "bs", "ca", "ce", "cs", "cu", "cy", "da", "de", "el",
        "en", "eo", "es", "et", "eu", "fa", "fi", "fo", "fr", "fy", "ga", "gl", "gu", "gv", "he", "hi", "hr", "ht", "hu",
        "hy", "ia", "id", "io", "is", "it", "ja", "ka", "kk", "kl", "km", "kn", "ko", "kw", "la", "lb", "lo", "lt", "lv",
        "mg", "mk", "ml", "mn", "mr", "ms", "mt", "my", "nb", "ne", "nl", "nn", "nv", "oc", "or", "pa", "pi", "pl", "ps",
        "pt", "ro", "ru", "sa", "si", "sk", "sl", "so", "sq", "sr", "sv", "sw", "ta", "te", "tg", "th", "tk", "tl", "tr",
        "ug", "uk", "ur", "uz", "vi", "vo", "wo", "xh", "yi", "zh", "zu",
    ]
}

extension Word {
    public static let TEXT_FIELDS: [WordField] = [
        WordField(\.language), WordField(\.headword), WordField(\.reading), WordField(\.surface), WordField(\.partOfSpeech),
        WordField(\.meaning), WordField(\.meaningSource), WordField(\.sentence), WordField(\.origin), WordField(\.spokenForm),
    ]
}
