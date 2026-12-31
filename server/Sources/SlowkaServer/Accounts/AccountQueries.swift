enum ACCOUNT_QUERIES {
    static let SCHEMA = """
        CREATE TABLE IF NOT EXISTS account (
            id TEXT PRIMARY KEY, email TEXT NOT NULL UNIQUE, password_salt TEXT NOT NULL, password_hash TEXT NOT NULL,
            created_at REAL NOT NULL
        );
        CREATE TABLE IF NOT EXISTS entry_code (email TEXT PRIMARY KEY, hash TEXT NOT NULL, expires_at REAL NOT NULL);
        CREATE TABLE IF NOT EXISTS session (
            id TEXT PRIMARY KEY, token_hash TEXT NOT NULL UNIQUE,
            account_id TEXT NOT NULL REFERENCES account (id) ON DELETE CASCADE, device TEXT NOT NULL, last_used_at REAL NOT NULL
        );
        CREATE TABLE IF NOT EXISTS chosen_dictionaries (
            account_id TEXT PRIMARY KEY REFERENCES account (id) ON DELETE CASCADE, languages TEXT NOT NULL
        );
        PRAGMA journal_mode = WAL;
        PRAGMA foreign_keys = ON;
        """
    static let ACCOUNT_BY_EMAIL = "SELECT id, email, password_salt, password_hash FROM account WHERE email = ?"
    static let ACCOUNT_BY_ID = "SELECT id, email, password_salt, password_hash FROM account WHERE id = ?"
    static let ACCOUNT_IDS = "SELECT id FROM account"
    static let SET_PASSWORD = """
        INSERT INTO account (id, email, password_salt, password_hash, created_at) VALUES (?, ?, ?, ?, ?)
        ON CONFLICT (email) DO UPDATE SET password_salt = excluded.password_salt, password_hash = excluded.password_hash
        RETURNING id
        """
    static let CHANGE_PASSWORD = """
        UPDATE account SET password_salt = ?, password_hash = ? WHERE id = (SELECT account_id FROM session WHERE id = ?)
        """
    static let DELETE_ACCOUNT = "DELETE FROM account WHERE id = ?"
    static let SIGN_EVERYONE_OUT = "DELETE FROM session; DELETE FROM entry_code; VACUUM;"
    static let EMPTY_JOURNAL = "PRAGMA wal_checkpoint(TRUNCATE)"

    static let FIND_LANGUAGES = "SELECT languages FROM chosen_dictionaries WHERE account_id = ?"
    static let SET_LANGUAGES = "INSERT OR REPLACE INTO chosen_dictionaries (account_id, languages) VALUES (?, ?)"

    static let SET_CODE = "INSERT OR REPLACE INTO entry_code (email, hash, expires_at) VALUES (?, ?, ?)"
    static let FIND_CODE = "SELECT email FROM entry_code WHERE email = ? AND hash = ? AND expires_at > ?"
    static let DELETE_CODE = "DELETE FROM entry_code WHERE email = ?"
    static let DELETE_CODE_OF_ACCOUNT = "DELETE FROM entry_code WHERE email = (SELECT email FROM account WHERE id = ?)"
    static let DELETE_EXPIRED_CODES = "DELETE FROM entry_code WHERE expires_at <= ?"

    static let ADD_SESSION = """
        INSERT INTO session (id, token_hash, account_id, device, last_used_at)
        SELECT ?, ?, id, ?, ? FROM account WHERE id = ? AND password_hash = ?
        RETURNING id
        """
    static let FIND_SESSION = "SELECT id, account_id FROM session WHERE token_hash = ? AND last_used_at > ?"
    static let MARK_USE = "UPDATE session SET last_used_at = ? WHERE id = ? AND last_used_at <= ?"
    static let DEVICES = """
        SELECT id, device, last_used_at FROM session WHERE account_id = ? AND last_used_at > ? ORDER BY last_used_at DESC, id
        """
    static let DELETE_SESSION = "DELETE FROM session WHERE id = ? AND account_id = ?"
    static let DELETE_SESSIONS = "DELETE FROM session WHERE account_id = ?"
    static let DELETE_OTHER_SESSIONS = "DELETE FROM session WHERE account_id = ? AND id <> ?"
    static let DELETE_UNUSED_SESSIONS = "DELETE FROM session WHERE last_used_at <= ?"
}
