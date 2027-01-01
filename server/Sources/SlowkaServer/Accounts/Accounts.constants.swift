import Sync
import WordModel

extension AccountStore {
    enum FILES {
        static let DATABASE = "accounts.sqlite"
    }

    enum LIFETIMES {
        static let ENTRY_CODE_IN_SECONDS = 24.0 * 60 * 60
        static let UNUSED_SESSION_IN_SECONDS = 180.0 * 24 * 60 * 60
    }

    static let LANGUAGE_SEPARATOR = ","
    static let SECONDS_BETWEEN_USE_MARKS = 60.0 * 60
    static let TIME_BETWEEN_CLEANINGS = Duration.seconds(60 * 60)
}

extension Secret {
    static let CODE_ALPHABET = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    static let CODE_PART_LENGTH = 5
    static let CODE_PARTS = 2
    static let CODE_SEPARATOR = "-"
    static let TOKEN_LENGTH_IN_BYTES = 32
}

extension Email {
    static let MAX_LENGTH_IN_BYTES = 254
}

extension Accounts {
    static let MIN_PASSWORD_LENGTH = 10
    static let COMMON_PASSWORDS: Set<String> = [
        "0000000000", "0123456789", "0987654321", "1111111111", "1234512345", "123456789a", "1234567890", "12345678900",
        "12345678910", "123456789123", "1q2w3e4r5t", "1q2w3e4r5t6y", "1qaz2wsx3edc", "aaaaaaaaaa", "haslo12345",
        "haslohaslo", "iloveyou123", "password12", "password123", "password1234", "polska12345", "q1w2e3r4t5",
        "qwerty1234", "qwerty12345", "qwerty123456", "qwertyuiop", "zaq12wsxcde3",
    ]
}

extension PasswordHasher {
    static let ROUNDS = 1 << 15
    static let BLOCK_SIZE = 8
    static let PARALLELISM = 3
    static let SALT_LENGTH_IN_BYTES = 16
    static let HASH_LENGTH_IN_BYTES = 32
    static let MAX_PASSWORD_IN_BYTES = 1000
}

enum SESSION_COOKIE {
    static let NAME = SYNC_API.SESSION_COOKIE
    static let PATH = "/"
    static let LIFETIME_IN_SECONDS = 400 * 24 * 60 * 60
}

enum DEVICE_NAMES {
    static let WINDOWS_APP = "\(APP.NAME) for Windows"
    static let BY_USER_AGENT = [
        (SYNC_API.MAC_APP, "\(APP.NAME) na Macu"), (WINDOWS_APP, "\(APP.NAME) na Windowsie"), ("iPhone", "iPhone"),
        ("iPad", "iPad"), ("Android", "Android"),
        ("Macintosh", "Przeglądarka na Macu"), ("Windows", "Przeglądarka na Windowsie"),
        ("Linux", "Przeglądarka na Linuksie"),
    ]
    static let OTHER = "Inne urządzenie"
}
