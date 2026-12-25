import AppKit

enum ScreenSnip {
    static var isAllowed: Bool { CGPreflightScreenCaptureAccess() }

    static func requestPermission() { CGRequestScreenCaptureAccess() }

    static func take() async throws -> NSImage? {
        let file = FileManager.default.temporaryDirectory.appending(path: "slowka-\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: file) }
        let tool = Process()
        tool.executableURL = URL(filePath: TOOL.PATH)
        tool.arguments = [TOOL.SELECT_AREA, TOOL.WITHOUT_SOUND, file.path]
        try await withCheckedThrowingContinuation { (finished: CheckedContinuation<Void, Error>) in
            tool.terminationHandler = { _ in finished.resume() }
            do {
                try tool.run()
            } catch {
                finished.resume(throwing: error)
            }
        }
        return NSImage(contentsOf: file)
    }
}
