import Foundation

extension URL {
    var downloadDate: String {
        get throws {
            let modified = try resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate!
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = DictionaryContents.DATE_FORMAT
            return formatter.string(from: modified)
        }
    }
}
