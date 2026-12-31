import Foundation
import WordModel

public nonisolated enum APP_DEFAULTS {
    public static let DICTIONARY_FOLDER = "dictionaries"
    public static let RECORDINGS_FOLDER = "recordings"
}

extension AppModel {
    enum DATA_FOLDER {
        static let ENVIRONMENT_VARIABLE = "SLOWKA_DATA"
        static let NAME = "Slowka"
    }

    enum TEXTS {
        static let DAMAGED_SETTINGS =
            "Plik z ustawieniami był uszkodzony, więc wróciły ustawienia początkowe. Twoje słowa są na miejscu."
        static let MISSING_DICTIONARIES = "Brakuje słowników: "
        static let WHERE_TO_ADD = ". Zajrzyj do ustawień, do zakładki „Języki i głosy”."
        static let BACKUP_FAILED = "Słowa są zapisane, ale nie udało się zrobić ich kopii zapasowej. "
    }
}

extension AppSettings {
    enum FILES {
        static let SETTINGS = "settings.json"
        static let DAMAGED_SETTINGS = "settings-damaged.json"
    }
}

extension AppDelegate {
    enum TIMES {
        static let NOTICE = Duration.seconds(3)
        static let FAILURE = Duration.seconds(4)
        static let WAIT_FOR_SERVICE_OR_FILE = Duration.milliseconds(400)
    }

    enum SAVED_FRAMES {
        static let MAIN_WINDOW = "main"
        static let SETTINGS_WINDOW = "settings"
    }
}

extension FloatingPanel {
    enum LAYOUT {
        static let CURSOR_DISTANCE: CGFloat = 18
        static let SCREEN_MARGIN: CGFloat = 12
    }

    enum TIMES {
        static let EXTRA_WHILE_POINTED_AT = Duration.seconds(1)
    }
}
