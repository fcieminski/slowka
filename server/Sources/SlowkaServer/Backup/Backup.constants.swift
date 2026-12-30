import Foundation

extension ServerBackup {
    static let UNFINISHED_COPY = "unfinished-copy"
}

enum ARCHIVER {
    static let PROGRAM = URL(filePath: "/usr/bin/tar")
    static let ENVIRONMENT = ["COPYFILE_DISABLE": "1"]

    static func arguments(for folder: URL) -> [String] { ["-C", folder.path, "-czf", "-", "."] }
}
