enum CATALOG_QUERIES {
    static let SCHEMA = """
        CREATE TABLE language (
            code TEXT PRIMARY KEY,
            wiktionary_name TEXT NOT NULL,
            word_count INTEGER NOT NULL
        ) WITHOUT ROWID;

        CREATE TABLE popularity (
            language TEXT NOT NULL,
            headword TEXT NOT NULL,
            label TEXT NOT NULL,
            language_count INTEGER NOT NULL,
            PRIMARY KEY (language, headword, label)
        ) WITHOUT ROWID;

        CREATE TABLE redirect (
            title TEXT NOT NULL,
            target TEXT NOT NULL
        );
        """

    static let INSERT_LANGUAGE = "INSERT INTO language VALUES (?, ?, ?)"
    static let INSERT_POPULARITY = "INSERT INTO popularity VALUES (?, ?, ?, ?)"
    static let INSERT_REDIRECT = "INSERT INTO redirect VALUES (?, ?)"
    static let LANGUAGES = "SELECT code, wiktionary_name, word_count FROM language ORDER BY code"
    static let POPULARITIES = "SELECT headword, label, language_count FROM popularity WHERE language = ?"
    static let REDIRECTS = "SELECT title, target FROM redirect ORDER BY rowid"
    static let FINISH = "VACUUM"
}
