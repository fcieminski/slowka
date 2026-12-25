import Foundation

public enum AnkiPackage {
    public static func write(_ notes: [AnkiNote], options: AnkiOptions, to file: URL) throws {
        let files = FileManager.default
        let workspace = files.temporaryDirectory.appending(path: FILES.WORKSPACE_PREFIX + UUID().uuidString)
        let contents = workspace.appending(path: FILES.CONTENTS)
        let package = workspace.appending(path: FILES.PACKAGE)
        try files.createDirectory(at: contents, withIntermediateDirectories: true)
        defer { try? files.removeItem(at: workspace) }

        try AnkiCollection(file: contents.appending(path: FILES.COLLECTION), options: options).write(notes)
        try writeMedia(options.audio ? notes.compactMap(\.audio) : [], to: contents)
        try zip(contents, to: package)
        try Data(contentsOf: package, options: .mappedIfSafe).write(to: file, options: .atomic)
    }

    private static func writeMedia(_ recordings: [URL], to folder: URL) throws {
        let unique = Dictionary(recordings.map { ($0.lastPathComponent, $0) }, uniquingKeysWith: { first, _ in first })
        var names: [String: String] = [:]
        for (index, recording) in unique.values.enumerated() {
            names[String(index)] = recording.lastPathComponent
            try FileManager.default.copyItem(at: recording, to: folder.appending(path: String(index)))
        }
        try JSONEncoder().encode(names).write(to: folder.appending(path: FILES.MEDIA_LIST), options: .atomic)
    }

    private static func zip(_ folder: URL, to package: URL) throws {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(filePath: ZIP.PROGRAM)
        process.arguments = [ZIP.OPTIONS, package.path, "."]
        process.currentDirectoryURL = folder
        process.standardOutput = output
        process.standardError = output
        try process.run()
        let message = String(decoding: output.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw AnkiExportError(details: message) }
    }
}
