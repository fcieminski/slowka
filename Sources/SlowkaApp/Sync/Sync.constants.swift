import Foundation

extension SyncModel {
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
        static let PURPOSE = "Zaloguj się, żeby słowa trafiły na stronę"
        static let PURPOSE_DETAILS = """
            Wystarczy raz. Lista na Macu, na stronie i w telefonie będzie wspólna, a zmiany będą przechodzić same w obie strony. \
            Najpierw zapisze się kopia Twoich słów.
            """
        static let EMAIL_PROMPT = "ten sam co na stronie"
        static let PASSWORD_PROMPT = "to samo co na stronie"
        static let ACCOUNT_HINT = "Konto i nowe hasło ustawisz na stronie, jednorazowym kodem."
        static let WAITING = "Nic nie przepadnie: zmiany zostają na tym Macu i wyślą się po udanym połączeniu."
        static let DISCONNECTING = "Słowa zostaną na tym Macu i na serwerze, ale zmiany przestaną przechodzić."
    }
}
