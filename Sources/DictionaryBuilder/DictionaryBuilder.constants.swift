extension DictionaryError {
    enum TEXTS {
        static let UNREACHABLE =
            "Nie udało się pobrać danych słownika. Sprawdź połączenie z internetem, a jeśli działa, spróbuj później."
        static let DAMAGED = "Pobrany słownik jest uszkodzony, więc nie został dodany. Spróbuj jeszcze raz."
        static let MISSING = "Tego słownika nie da się teraz pobrać. Sprawdź, czy jest nowsza wersja Kotobako."
        static let NOT_SAVED =
            "Nie udało się zapisać słownika. Sprawdź, czy na dysku jest wolne miejsce, i spróbuj jeszcze raz."
    }
}

extension DictionaryBuilder {
    static let MIN_WORDS = 500
}

extension AllDictionaries {
    static let FOLDER = "dictionaries"
    static let UNFINISHED_FOLDER = "dictionaries-unfinished"
}
