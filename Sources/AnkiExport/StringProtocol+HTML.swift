import Foundation

extension StringProtocol {
    var html: String {
        replacingOccurrences(of: NoteContent.FIELD_SEPARATOR, with: "")
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "[", with: "&#91;")
            .split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
            .joined(separator: "<br>")
    }
}
