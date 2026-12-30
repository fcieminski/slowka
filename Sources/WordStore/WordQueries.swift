enum WORD_QUERIES {
    static let CHECK = "PRAGMA quick_check(1)"
    static let CHECK_PASSED = "ok"
    static let REQUIRE_TABLE = "SELECT 1 FROM word LIMIT 1"
    static let SCHEMA = """
        CREATE TABLE IF NOT EXISTS word (
            id TEXT PRIMARY KEY, language TEXT NOT NULL, headword TEXT NOT NULL, reading TEXT NOT NULL, surface TEXT NOT NULL,
            part_of_speech TEXT NOT NULL, meaning TEXT NOT NULL, meaning_source TEXT NOT NULL, sentence TEXT NOT NULL,
            origin TEXT NOT NULL, needs_review INTEGER NOT NULL, spoken_form TEXT NOT NULL,
            created_at REAL NOT NULL, modified_at REAL NOT NULL,
            UNIQUE (language, headword, reading)
        );
        CREATE TABLE IF NOT EXISTS deleted_word (
            language TEXT NOT NULL, headword TEXT NOT NULL, reading TEXT NOT NULL, id TEXT NOT NULL,
            PRIMARY KEY (language, headword, reading)
        );
        CREATE INDEX IF NOT EXISTS deleted_word_id ON deleted_word (id);
        PRAGMA journal_mode = WAL;
        """
    static let VERSION = "PRAGMA user_version"
    static let VERSION_WITH_LEARNED = 1
    static let ADD_LEARNED = """
        ALTER TABLE word ADD COLUMN is_learned INTEGER NOT NULL DEFAULT 0;
        PRAGMA user_version = \(VERSION_WITH_LEARNED);
        """
    private static let FIRST_COLUMNS = """
        id, language, headword, reading, surface, part_of_speech, meaning, meaning_source, sentence, origin, needs_review,
        spoken_form, created_at, modified_at
        """
    static let COLUMNS = FIRST_COLUMNS + ", is_learned"
    static let ALL = "SELECT \(COLUMNS) FROM word ORDER BY created_at DESC"
    static let ALL_BEFORE_LEARNED = "SELECT \(FIRST_COLUMNS), 0 FROM word ORDER BY created_at DESC"
    static let SAME = "SELECT \(COLUMNS) FROM word WHERE language = ? AND headword = ? AND reading = ?"
    static let INSERT = "INSERT INTO word (\(COLUMNS)) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)"
    static let UPDATE = """
        UPDATE word SET id = ?1, language = ?2, headword = ?3, reading = ?4, surface = ?5, part_of_speech = ?6, meaning = ?7,
            meaning_source = ?8, sentence = ?9, origin = ?10, needs_review = ?11, spoken_form = ?12, created_at = ?13,
            modified_at = ?14, is_learned = ?15
        WHERE id = ?1
        """
    static let SET_LEARNED = "UPDATE word SET is_learned = ? WHERE id = ?"
    static let DELETE = "DELETE FROM word WHERE id = ?"
    static let COPY = "VACUUM INTO ?"
    static let REMEMBER_DELETED =
        "INSERT OR REPLACE INTO deleted_word SELECT language, headword, reading, id FROM word WHERE id = ?"
    static let REMEMBER_DELETED_ELSEWHERE = "INSERT OR REPLACE INTO deleted_word VALUES (?, ?, ?, ?)"
    static let COUNT = "SELECT count(*) FROM word"
    static let ROW_SIZE_IN_BYTES = 300
    static let SIZE_IN_BYTES = """
        SELECT (SELECT count(*) * \(ROW_SIZE_IN_BYTES) FROM word_change)
            + (SELECT coalesce(sum(octet_length(
                language || headword || reading || surface || part_of_speech || meaning || sentence || origin)), 0) FROM word)
            + (SELECT coalesce(sum(octet_length(language || headword || reading)), 0) FROM deleted_word)
        """
    static let ALL_DELETED = "SELECT language, headword, reading, id FROM deleted_word"
    static let ADD_DELETED = "INSERT OR IGNORE INTO deleted_word VALUES (?, ?, ?, ?)"
    static let DELETED_ID = "SELECT id FROM deleted_word WHERE language = ? AND headword = ? AND reading = ?"
    static let FORGET_DELETED = "DELETE FROM deleted_word WHERE id = ?"
}
