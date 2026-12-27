import Foundation

extension AnkiPackage {
    enum FILES {
        static let WORKSPACE_PREFIX = "slowka-anki-"
        static let CONTENTS = "contents"
        static let COLLECTION = "collection.anki21"
        static let MEDIA_LIST = "media"
        static let PACKAGE = "slowka.apkg"
    }

    enum ZIP {
        static let PROGRAM = "/usr/bin/zip"
        static let OPTIONS = "-XDrq"
    }
}

extension AnkiDeck {
    static let PARENT = "Słówka"
    static let FIRST_ID: Int64 = 1_798_055_800_000
    static let ID_RANGE: UInt64 = 1_000_000_000
    static let DEFAULT = AnkiDeck(id: 1, name: "Default")
    static let DEFAULT_PRESET_ID = 1
}

extension NoteNumbers {
    static let MAX_CARDS_PER_NOTE: Int64 = 2
    static let SPREAD_MILLISECONDS: UInt64 = 3_600_000
    static let FIRST_POSITION_TIME: TimeInterval = 1_796_083_200
    static let SECONDS_PER_POSITION: TimeInterval = 600
}

extension NoteType {
    static let ID: Int64 = 1_798_055_700_001
    static let MODIFIED_AT: Int64 = 1_798_320_300
    static let NAME = "Słówka"
    static let FIRST_FIELD_ID: Int64 = 1_798_055_700_100
    static let FIRST_TEMPLATE_ID: Int64 = 1_798_055_700_200
}

extension NoteContent {
    static let FIELD_SEPARATOR = "\u{1F}"
    static let MACHINE_TRANSLATION = "tłumaczenie maszynowe"
    static let YES = "1"
}

extension MarkedSentence {
    static let GAP = "[…]"
    static let ANSWER = "answer"
}
