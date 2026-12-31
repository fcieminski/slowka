import AppKit
import SQLite3

enum SERVICE {
    static let NAME = "Dodaj do Kotobako"
    static let PASTEBOARD = NSPasteboard.Name("slowka-acceptance")
    static let SELECT_WORD = "SELECT 1 FROM word WHERE surface = ?"
    static let MAX_WAIT_SECONDS = 10.0
    static let POLLING_SECONDS = 0.02
    static let PAUSE_SECONDS = 0.7
}

struct Report: Encodable {
    var saved: Bool
    var seconds = 0.0
    var frontChanged = false
}

func isSaved(_ word: String, in folder: String) -> Bool {
    var database: OpaquePointer?
    var statement: OpaquePointer?
    defer {
        sqlite3_finalize(statement)
        sqlite3_close(database)
    }
    guard sqlite3_open_v2(folder + "/slowka.sqlite", &database, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { return false }
    sqlite3_prepare_v2(database, SERVICE.SELECT_WORD, -1, &statement, nil)
    sqlite3_bind_text(statement, 1, word, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
    return sqlite3_step(statement) == SQLITE_ROW
}

func wait(seconds: Double) {
    RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds))
}

let folder = CommandLine.arguments[1]
let words = CommandLine.arguments.dropFirst(2)
let pasteboard = NSPasteboard(name: SERVICE.PASTEBOARD)
var report = Report(saved: !words.isEmpty)
for word in words {
    pasteboard.clearContents()
    pasteboard.setString(word, forType: .string)
    let front = NSWorkspace.shared.frontmostApplication
    let start = Date()
    _ = NSPerformService(SERVICE.NAME, pasteboard)
    while !isSaved(word, in: folder), Date().timeIntervalSince(start) < SERVICE.MAX_WAIT_SECONDS {
        wait(seconds: SERVICE.POLLING_SECONDS)
    }
    report.seconds = max(report.seconds, Date().timeIntervalSince(start))
    wait(seconds: SERVICE.PAUSE_SECONDS)
    report.saved = report.saved && isSaved(word, in: folder)
    report.frontChanged = report.frontChanged || NSWorkspace.shared.frontmostApplication != front
}
pasteboard.releaseGlobally()
print(String(decoding: try JSONEncoder().encode(report), as: UTF8.self))
