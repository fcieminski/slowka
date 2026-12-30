import Foundation

extension SyncConnection {
    public static func load(from file: URL) -> SyncConnection? {
        try? JSONDecoder().decode(SyncConnection.self, from: Data(contentsOf: file))
    }

    public func save(to file: URL) throws {
        try? FileManager.default.removeItem(at: file)
        let data = try JSONEncoder().encode(self)
        let attributes: [FileAttributeKey: Any] = [.posixPermissions: Self.OWNER_ONLY]
        guard FileManager.default.createFile(atPath: file.path, contents: data, attributes: attributes) else {
            throw CocoaError(.fileWriteUnknown, userInfo: [NSFilePathErrorKey: file.path])
        }
    }
}
