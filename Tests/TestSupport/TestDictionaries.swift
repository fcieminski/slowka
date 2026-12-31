import Foundation
import Lexicon
import WordModel

public enum TestDictionaries {
    private static let RESOURCES = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../Resources")
        .standardizedFileURL
    private static let CATALOG = "dictionary-catalog.sqlite"
    public static let FOLDER = RESOURCES.appending(path: "dictionaries")
    public static let IS_BUILT = FileManager.default.fileExists(atPath: FOLDER.path)
    public static let HOW_TO_BUILD = "The dictionaries are missing, run ./build.sh first"

    public static let LEXICON = Result { try Lexicon(folder: FOLDER) }

    public static func linkUsual(into resources: URL) throws {
        let folder = resources.appending(path: FOLDER.lastPathComponent)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try link(CATALOG, into: resources)
        try Languages.USUAL.forEach { try link(dictionary: $0, into: resources) }
    }

    public static func link(dictionary language: String, into resources: URL) throws {
        try link("\(FOLDER.lastPathComponent)/\(language).sqlite", into: resources)
    }

    private static func link(_ file: String, into resources: URL) throws {
        try FileManager.default.createSymbolicLink(
            at: resources.appending(path: file), withDestinationURL: RESOURCES.appending(path: file))
    }
}
