import Capture
import Hummingbird

enum REQUEST_LIMITS {
    static let MAX_HEADERS_IN_BYTES = 8 * 1024
    static let MAX_VISITOR_BODY_IN_BYTES = 8 * 1024
    static let MAX_BODY_IN_BYTES = 64 * 1024
    static let MAX_SYNC_BODY_IN_BYTES = 32 * 1024 * 1024
}

enum MESSAGES {
    static let WRONG_EMAIL = "Wpisz poprawny adres e-mail."
    static let WRONG_SIGN_IN = "Zły e-mail albo hasło."
    static let WRONG_PASSWORD = "Złe hasło."
    static let SHORT_PASSWORD = "Hasło musi mieć co najmniej \(Accounts.MIN_PASSWORD_LENGTH) znaków."
    static let LONG_PASSWORD = "To hasło jest za długie. Wymyśl krótsze."
    static let COMMON_PASSWORD = "To hasło jest za łatwe do odgadnięcia. Wymyśl inne."
    static let WRONG_CODE = "Ten kod nie pasuje do tego adresu albo już wygasł. Poproś o nowy."
    static let CODE_NOT_SENT = "Nie udało się wysłać kodu. Spróbuj ponownie później."
    static let SIGNED_OUT = "Zaloguj się jeszcze raz."
    static let WRONG_KEY = "Ten klucz nie pozwala zarządzać serwerem."
    static let OTHER_SITE = "To żądanie przyszło z innej strony."
    static let NO_WORD = "Nie ma już tego słowa na liście."
    static let NO_PLACE = "Nie ma takiego miejsca w tekście."
    static let EMPTY_WORD = "Wpisz słowo."
    static let LAST_DICTIONARY = "Zostaw co najmniej jeden słownik."
    static let UNKNOWN_LANGUAGE = "Nieznany język."
    static let TOO_LONG = "Tekst jest za długi. Skróć go i spróbuj jeszcze raz."
    static let FULL_LIST = "Na liście nie ma już miejsca. Usuń słowa, których nie potrzebujesz."
    static let FAILED = "Błąd serwera. Daj znać osobie, która go prowadzi."
    static let BY_CAPTURE_ERROR: [CaptureError: String] = [
        .empty: "W tym tekście nie ma żadnego słowa.",
        .tooLong: TOO_LONG,
    ]
}

let ORIGIN_SCHEMES = ["http://", "https://"]

let CONTENT_SECURITY_POLICY: ContentSecurityPolicy = [
    .defaultSrc(.self),
    .baseURI(.none),
    .formAction(.self),
    .frameAncestors(.none),
]
