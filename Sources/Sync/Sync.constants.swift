import Foundation
import WordModel

public enum SYNC_API {
    public static let USUAL_ADDRESS = "https://kotobako.alwaysdata.net"
    public static let CHANGES_PATH = "api/sync"
    public static let SESSION_PATH = "api/session"
    public static let SESSION_COOKIE = "slowka_session"
    public static let MAC_APP = "Slowka for Mac"
}

enum HTTP {
    static let POST = "POST"
    static let DELETE = "DELETE"
    static let SUCCESS = 200..<300
    static let BAD_REQUEST = 400
    static let UNAUTHORIZED = 401
    static let JSON = "application/json"
    static let UNENCRYPTED = "http"
    static let ENCRYPTED = "https"
    static let SCHEMES = [UNENCRYPTED, ENCRYPTED]
    static let HOME_NETWORK_SUFFIX = ".local"
}

extension SyncConnection {
    static let OWNER_ONLY = 0o600
}

extension SyncClient {
    static let TIMEOUT_IN_SECONDS = 20.0
}

extension SyncError {
    enum TEXTS {
        static let WRONG_ADDRESS = "Ten adres jest niepoprawny. Powinien wyglądać na przykład tak: https://slowka.example.pl"
        static let UNENCRYPTED = "Serwer poza domową siecią musi mieć adres zaczynający się od https://."
        static let UNREACHABLE = "Serwer nie odpowiada. Sprawdź, czy działa i czy adres się nie zmienił."
        static let SIGNED_OUT = "Serwer wylogował tego Maca. Zaloguj się jeszcze raz."
        static let NOT_SLOWKA = "Pod tym adresem nie ma serwera \(APP.NAME) albo jest jego inna wersja."
    }
}
