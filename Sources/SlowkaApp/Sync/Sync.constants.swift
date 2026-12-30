import Foundation

extension SyncModel {
    static let USUAL_ADDRESS = "http://localhost:4280"

    enum FILES {
        static let CONNECTION = "connection.json"
    }

    enum TIMES {
        static let BETWEEN_SYNCS = Duration.seconds(60)
        static let WAIT_FOR_MORE_CHANGES = Duration.seconds(1)
    }
}

extension Notification.Name {
    static let wordsWillBeReceived = Notification.Name("wordsWillBeReceived")
}

extension SyncSettings {
    enum TEXTS {
        static let PURPOSE = "Ta sama lista słów na Macu i na stronie"
        static let PURPOSE_DETAILS = """
            Stronę otworzysz też w telefonie. Obie listy połączą się w jedną, a zmiany będą przechodzić same w obie strony. \
            Najpierw zapisze się kopia Twoich słów.
            """
        static let ACCOUNT_HINT = "Zaloguj się tak samo jak na stronie. Konto założysz i nowe hasło ustawisz też na stronie."
        static let WAITING = "Nic nie przepadnie: zmiany zostają na tym Macu i wyślą się po udanym połączeniu."
        static let DISCONNECTING = "Słowa zostaną na tym Macu i na serwerze, ale zmiany przestaną przechodzić."
    }
}
