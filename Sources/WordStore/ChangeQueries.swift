enum CHANGE_QUERIES {
    static let SCHEMA =
        """
        CREATE TABLE IF NOT EXISTS word_change (
            id TEXT PRIMARY KEY, text_at REAL NOT NULL, learned_at REAL NOT NULL, review_at REAL NOT NULL, revision INTEGER NOT NULL
        );
        CREATE INDEX IF NOT EXISTS word_change_revision ON word_change (revision);
        INSERT OR IGNORE INTO word_change SELECT id, modified_at, modified_at, modified_at, 1 FROM word;
        INSERT OR IGNORE INTO word_change SELECT id, 0, 0, 0, 1 FROM deleted_word;
        CREATE TRIGGER IF NOT EXISTS word_after_insert AFTER INSERT ON word BEGIN
            \(remember("NEW.id", text: "1", learned: "1", review: "1"))
        END;
        CREATE TRIGGER IF NOT EXISTS word_after_update AFTER UPDATE ON word BEGIN
            \(remember(
                "NEW.id",
                text: "NEW.modified_at <> OLD.modified_at",
                learned: "NEW.is_learned <> OLD.is_learned",
                review: "NEW.needs_review <> OLD.needs_review"))
        END;
        CREATE TRIGGER IF NOT EXISTS word_after_delete AFTER DELETE ON word BEGIN
            \(remember("OLD.id", text: "1", learned: "1", review: "1"))
        END;
        """

    static let REVISION = "SELECT coalesce(max(revision), 0) FROM word_change"
    static let WORDS_AFTER = CHANGED_WORDS + " WHERE revision > ?"
    static let WORD = CHANGED_WORDS + " WHERE id = ?"
    static let DELETIONS_AFTER = DELETIONS + " AND revision > ?"
    static let DELETION = DELETIONS + " AND id = ?"
    static let SET_TIMES = """
        INSERT INTO word_change VALUES (?, ?, ?, ?, \(NEXT_REVISION))
        ON CONFLICT (id) DO UPDATE SET
            text_at = excluded.text_at, learned_at = excluded.learned_at, review_at = excluded.review_at,
            revision = excluded.revision
        """

    private static let NOW = "unixepoch('subsec')"
    private static let CHANGED_AT = "max(text_at, learned_at, review_at)"
    private static let NEXT_TIME = "max(excluded.text_at, \(CHANGED_AT) + \(CHANGE_TIME.STEP_IN_SECONDS))"
    private static let NEXT_REVISION = "(\(REVISION)) + 1"
    private static let CHANGED_WORDS = """
        SELECT \(WORD_QUERIES.COLUMNS), text_at, learned_at, review_at FROM word JOIN word_change USING (id)
        """
    private static let DELETIONS = """
        SELECT id, language, headword, reading, \(CHANGED_AT) FROM word_change LEFT JOIN deleted_word USING (id)
        WHERE id NOT IN (SELECT id FROM word)
        """

    private static func remember(_ id: String, text: String, learned: String, review: String) -> String {
        """
        INSERT INTO word_change VALUES (\(id), \(NOW), \(NOW), \(NOW), \(NEXT_REVISION))
            ON CONFLICT (id) DO UPDATE SET
                text_at = iif(\(text), \(NEXT_TIME), text_at),
                learned_at = iif(\(learned), \(NEXT_TIME), learned_at),
                review_at = iif(\(review), \(NEXT_TIME), review_at),
                revision = excluded.revision;
        """
    }
}
