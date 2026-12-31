import Foundation
import Lexicon

enum TestDictionaries {
    static let LEXICON = Result { try Lexicon(folder: FOLDER) }
    private static let FOLDER = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../../Resources/dictionaries")
        .standardizedFileURL
}
