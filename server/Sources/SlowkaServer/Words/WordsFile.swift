import Foundation
import WordModel

enum WordsFile {
    static func text(_ words: [Word]) -> String {
        let rows = [WORDS_FILE.COLUMNS.map(\.title)] + words.map { word in WORDS_FILE.COLUMNS.map { $0.value(word) } }
        let lines = rows.map { $0.map(quoted).joined(separator: WORDS_FILE.SEPARATOR) + WORDS_FILE.LINE_END }
        return WORDS_FILE.BYTE_ORDER_MARK + lines.joined()
    }

    private static func quoted(_ text: String) -> String {
        let parts = text.utf8.split(separator: UInt8(ascii: "\""), omittingEmptySubsequences: false).map(Substring.init)
        return "\"\(parts.joined(separator: "\"\""))\""
    }
}
