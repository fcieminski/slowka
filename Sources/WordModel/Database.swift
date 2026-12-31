import Foundation
import SQLite3

public final class Database: @unchecked Sendable {
    private let handle: OpaquePointer
    private let lock = NSRecursiveLock()
    private var statements: [String: OpaquePointer] = [:]

    public init(path: String, readOnly: Bool = false) throws {
        var opened: OpaquePointer?
        let flags = readOnly ? SQLITE_OPEN_READONLY : SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE
        let code = sqlite3_open_v2(path, &opened, flags, nil)
        guard code == SQLITE_OK, let opened else {
            let message = opened.map { String(cString: sqlite3_errmsg($0)) } ?? "nie można otworzyć pliku"
            sqlite3_close(opened)
            throw DatabaseError(message: "\(message) (\(path))", isDamage: Self.DAMAGE_CODES.contains(code))
        }
        handle = opened
        sqlite3_busy_timeout(handle, Self.BUSY_TIMEOUT_MILLISECONDS)
    }

    deinit {
        statements.values.forEach { sqlite3_finalize($0) }
        sqlite3_close(handle)
    }

    public func execute(_ script: String) throws {
        try lock.withLock {
            guard sqlite3_exec(handle, script, nil, nil, nil) == SQLITE_OK else { throw lastError() }
        }
    }

    public func run(_ sql: String, _ values: [SQLValue] = []) throws {
        _ = try query(sql, values) { _ in () }
    }

    public func query<T>(_ sql: String, _ values: [SQLValue] = [], _ transform: (Row) throws -> T) throws -> [T] {
        try lock.withLock {
            let statement = try prepared(sql)
            defer {
                sqlite3_reset(statement)
                sqlite3_clear_bindings(statement)
            }
            for (index, value) in values.enumerated() { bind(value, to: statement, at: Int32(index + 1)) }
            var rows: [T] = []
            var code = sqlite3_step(statement)
            while code == SQLITE_ROW {
                rows.append(try transform(Row(statement: statement)))
                code = sqlite3_step(statement)
            }
            guard code == SQLITE_DONE else { throw lastError() }
            return rows
        }
    }

    public func transaction<Outcome>(_ work: () throws -> Outcome) throws -> Outcome {
        try lock.withLock {
            let isInsideOther = sqlite3_get_autocommit(handle) == 0
            if isInsideOther { return try work() }
            try execute(TRANSACTION.BEGIN)
            do {
                let outcome = try work()
                try execute(TRANSACTION.COMMIT)
                return outcome
            } catch {
                try? execute(TRANSACTION.ROLL_BACK)
                throw error
            }
        }
    }

    private func prepared(_ sql: String) throws -> OpaquePointer {
        if let statement = statements[sql] { return statement }
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, sql, -1, &statement, nil) == SQLITE_OK, let statement else { throw lastError() }
        statements[sql] = statement
        return statement
    }

    private func bind(_ value: SQLValue, to statement: OpaquePointer, at index: Int32) {
        switch value {
        case .text(let text): sqlite3_bind_text(statement, index, text, -1, Self.COPIED_BY_SQLITE)
        case .integer(let number): sqlite3_bind_int64(statement, index, number)
        case .real(let number): sqlite3_bind_double(statement, index, number)
        case .null: sqlite3_bind_null(statement, index)
        }
    }

    private func lastError() -> DatabaseError {
        DatabaseError(
            message: String(cString: sqlite3_errmsg(handle)), isDamage: Self.DAMAGE_CODES.contains(sqlite3_errcode(handle)))
    }
}
