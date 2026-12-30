import Foundation
import Testing

@testable import SlowkaServer

final class TestFolder: Sendable {
    let url = FileManager.default.temporaryDirectory.appending(path: "slowka-server-tests-\(UUID().uuidString)")

    func unpack(_ archive: Data) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let file = url.appending(path: "copy.tar.gz")
        try archive.write(to: file)
        let tar = try Process.run(ARCHIVER.PROGRAM, arguments: ["-C", url.path, "-xzf", file.path])
        tar.waitUntilExit()
        #expect(tar.terminationStatus == EXIT_SUCCESS)
        try FileManager.default.removeItem(at: file)
    }

    deinit { try? FileManager.default.removeItem(at: url) }
}
