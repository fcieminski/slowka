import DictionaryBuilder
import Foundation

nonisolated enum DictionarySite {
    static func download(_ address: URL) async throws -> URL? {
        let (file, response) = try await fetch(address)
        let status = (response as? HTTPURLResponse)?.statusCode
        if status == STATUS.SUCCESS { return file }
        try FileManager.default.removeItem(at: file)
        guard status == STATUS.NOT_FOUND || status == STATUS.GONE else { throw DictionaryError.unreachable }
        return nil
    }

    private static func fetch(_ address: URL) async throws -> (URL, URLResponse) {
        do {
            return try await URLSession.shared.download(from: address)
        } catch let error as URLError where NOT_SAVED.contains(error.code) {
            throw DictionaryError.notSaved
        } catch {
            throw DictionaryError.unreachable
        }
    }
}
