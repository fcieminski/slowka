import Foundation
import SQLite3

public struct DatabaseError: LocalizedError {
    public let message: String
    public let isDamage: Bool

    public init(message: String, isDamage: Bool) {
        self.message = message
        self.isDamage = isDamage
    }

    public var errorDescription: String? { "Baza danych: \(message)" }
}

public enum SQLValue: Sendable {
    case text(String)
    case integer(Int64)
    case real(Double)
    case null
}

extension Database {
    public struct Row {
        let statement: OpaquePointer

        public func text(_ column: Int32) -> String { sqlite3_column_text(statement, column).map { String(cString: $0) } ?? "" }
        public func integer(_ column: Int32) -> Int64 { sqlite3_column_int64(statement, column) }
        public func real(_ column: Int32) -> Double { sqlite3_column_double(statement, column) }
    }
}
