import Foundation
import WordModel

extension ResendMailer {
    static let ADDRESS = URL(string: "https://api.resend.com/emails")!
    static let TIMEOUT_IN_SECONDS = 15.0
    static let SUCCESS = 200..<300
}

enum MAIL_TEXTS {
    static let SENDER_NAME = APP.NAME
    static let NEW_ACCOUNT = Letter(subject: "Kod do założenia konta w \(APP.NAME)") { code, website in
        """
        Twój kod: \(code)

        Wpisz go na stronie \(website) razem z hasłem, które wymyślisz. Kod działa raz, przez dobę. Gdy poprosisz o następny, \
        ten przestanie działać.

        Jeśli to nie Ty prosisz o konto, nic nie rób. Bez kodu nikt go nie założy.
        """
    }

    static let NEW_PASSWORD = Letter(subject: "Kod do nowego hasła w \(APP.NAME)") { code, website in
        """
        Twój kod: \(code)

        Wpisz go na stronie \(website) razem z nowym hasłem. Kod działa raz, przez dobę. Gdy poprosisz o następny, ten \
        przestanie działać. Zapisane słowa zostaną, a pozostałe urządzenia się wylogują.

        Jeśli to nie Ty prosisz o nowe hasło, nic nie rób. Obecne hasło działa dalej.
        """
    }
}
