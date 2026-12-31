enum DICTIONARY_QUERIES {
    static let SCHEMA = """
        CREATE TABLE source (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            license TEXT NOT NULL,
            license_url TEXT NOT NULL,
            url TEXT NOT NULL,
            downloaded TEXT NOT NULL
        );

        CREATE TABLE part_of_speech (
            id INTEGER PRIMARY KEY,
            label TEXT NOT NULL,
            jmdict TEXT NOT NULL
        );

        CREATE TABLE entry (
            id INTEGER PRIMARY KEY,
            headword TEXT NOT NULL,
            reading TEXT NOT NULL,
            part_of_speech INTEGER NOT NULL,
            source INTEGER NOT NULL,
            senses TEXT NOT NULL,
            priority INTEGER NOT NULL
        );

        CREATE TABLE form (
            text TEXT NOT NULL,
            rank INTEGER NOT NULL,
            entry INTEGER NOT NULL,
            inflected INTEGER NOT NULL,
            headword TEXT,
            reading TEXT,
            PRIMARY KEY (text, rank, entry)
        ) WITHOUT ROWID;
        """

    static let INSERT_SOURCE = "INSERT INTO source VALUES (?, ?, ?, ?, ?, ?)"
    static let INSERT_PART_OF_SPEECH = "INSERT INTO part_of_speech VALUES (?, ?, ?)"
    static let INSERT_ENTRY = "INSERT INTO entry VALUES (?, ?, ?, ?, ?, ?, ?)"
    static let INSERT_FORM = "INSERT INTO form VALUES (?, ?, ?, ?, ?, ?)"

    static let FINISH = "ANALYZE; VACUUM"

    static func setVersion(_ version: Int64) -> String { "PRAGMA user_version = \(version)" }
}
