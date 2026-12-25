import SQLite3

extension Database {
    static let DAMAGE_CODES = [SQLITE_CORRUPT, SQLITE_NOTADB, SQLITE_ERROR]
    static let BUSY_TIMEOUT_MILLISECONDS: Int32 = 3000
    static let COPIED_BY_SQLITE = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
}
