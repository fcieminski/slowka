extension Database {
    enum TRANSACTION {
        static let BEGIN = "BEGIN IMMEDIATE"
        static let COMMIT = "COMMIT"
        static let ROLL_BACK = "ROLLBACK"
    }
}
