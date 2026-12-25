import Foundation
import WordModel

extension Database {
    func copy(to file: URL) throws {
        try? FileManager.default.removeItem(at: file)
        try run(WORD_QUERIES.COPY, [.text(file.path)])
    }
}
