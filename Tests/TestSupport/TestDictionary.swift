import Foundation

public enum TestDictionary {
    public static let PATH = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../Resources/dictionaries.sqlite")
        .standardizedFileURL.path
    public static let IS_BUILT = FileManager.default.fileExists(atPath: PATH)
    public static let HOW_TO_BUILD = "The dictionary is missing, run ./build.sh first"
}
