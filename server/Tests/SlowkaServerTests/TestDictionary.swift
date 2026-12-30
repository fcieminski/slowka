import Foundation
import Lexicon

enum TestDictionary {
    static let PATH = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../../Resources/dictionaries.sqlite")
        .standardizedFileURL.path
}
