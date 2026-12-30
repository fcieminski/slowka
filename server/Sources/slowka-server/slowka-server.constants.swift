import Foundation
import SlowkaServer

let RIGHTS_CLOSED_TO_OTHERS: mode_t = 0o077

enum COMMANDS {
    static let SERVE = "serve"
    static let CODE = "code"
    static let SIGN_OUT = "sign-out"
    static let BACKUP = "backup"
}

enum OPTIONS {
    static let HOST = "--host"
    static let PORT = "--port"
    static let DATA = "--data"
    static let DICTIONARY = "--dictionary"
    static let ALL: Set<String> = [HOST, PORT, DATA, DICTIONARY]
}

enum HOSTS {
    static let LOCAL_NAME = "localhost"
    static let THIS_COMPUTER: Set<String> = [SERVER_DEFAULTS.HOST, SERVER_DEFAULTS.EVERY_ADDRESS]
}

enum TEXTS {
    static let USAGE = """
        Polecenia:
          serve               uruchamia serwer, tak samo jak bez żadnego polecenia
          code <e-mail>       tworzy jednorazowy kod do założenia konta albo ustawienia nowego hasła
          sign-out <e-mail>   wylogowuje tę osobę ze wszystkich urządzeń
          backup > <plik>     zapisuje konta i słowa wszystkich osób do jednego pliku .tar.gz
        Opcje: --host <adres> --port <numer> --data <folder> --dictionary <plik>
        """
    static let STARTED = "Słówka działają pod adresem"
}
