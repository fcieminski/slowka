import Foundation
import WordModel

enum MANAGEMENT {
    static let KEY_PREFIX = "Bearer "
    static let ARCHIVE_TYPE = "application/gzip"
    static let ARCHIVE_PART_IN_BYTES = 256 * 1024
}

enum MANAGEMENT_TEXTS {
    static let NEW_ACCOUNT = "Kod do założenia konta"
    static let KNOWN_ACCOUNT = "Kod do ustawienia nowego hasła"
    static let CODE_WORKS_ONCE_UNTIL = "Działa raz, do"
    static let HOW_TO_USE_CODE = """
        Na stronie kliknij „Mam kod” i wpisz ten adres, kod i nowe hasło. Jeśli jesteś zalogowany, najpierw się wyloguj.
        """
    static let SIGNED_OUT = "Wylogowano ze wszystkich urządzeń"
}

extension EntryCode {
    static let EXPIRY = Date.FormatStyle.dateTime.day().month(.wide).hour().minute().locale(LOCALES.POLISH)
}
