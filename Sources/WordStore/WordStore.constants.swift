import Foundation
import WordModel

enum CHANGE_TIME {
    static let STEP_IN_SECONDS = 0.001
}

extension WordStore {
    enum FILES {
        static let DATABASE = "slowka.sqlite"
        static let DAMAGED_PREFIX = "slowka-damaged-"
        static let DAMAGED_SUFFIX = ".sqlite"
        static let RESTORED = "slowka-restored.tmp"
        static let JOURNAL_SUFFIXES = ["-wal", "-shm"]
    }
}

extension WordStoreError {
    enum ADVICE {
        static let DAMAGED = """
            Przywróć ten plik z kopii zapasowej, na przykład z Time Machine. Jeśli nie masz kopii, przenieś go w inne miejsce, \
            a aplikacja zacznie z pustym słownikiem.
            """
        static let UNAVAILABLE = """
            Sprawdź, czy na dysku jest wolne miejsce i czy pliku nie używa inny program. Potem uruchom \(APP.NAME) jeszcze raz.
            """
    }
}

extension BackupFolder {
    enum FILES {
        static let FOLDER = "backups"
        static let UNFINISHED = "unfinished.tmp"
        static let EXTENSION = "sqlite"
    }

    enum LIMITS {
        static let COPIES_OF_KIND = 30
    }
}

extension FileStamp {
    static let STYLE = Date.ISO8601FormatStyle(timeSeparator: .omitted, timeZone: .autoupdatingCurrent)
    static let PATTERN = "[0-9]{4}-[0-9]{2}-[0-9]{2}(-[0-9]{6})?"
}
