import Foundation
import zlib

final class ChunkReader {
    private let file: gzFile
    private var beginning = Data()

    init(_ url: URL) throws {
        guard let file = gzopen(url.path, "rb") else { throw DictionaryError.damaged }
        self.file = file
    }

    deinit { gzclose(file) }

    func next() throws -> Data? {
        while let part = try readPart() {
            guard let end = part.lastIndex(of: LineFile.LINE_END) else {
                beginning += part
                continue
            }
            let lines = beginning + part[..<end]
            beginning = part[(end + 1)...]
            return lines
        }
        defer { beginning = Data() }
        return beginning.isEmpty ? nil : beginning
    }

    private func readPart() throws -> Data? {
        var part = Data(count: Self.PART_SIZE)
        let count = part.withUnsafeMutableBytes { gzread(file, $0.baseAddress, UInt32($0.count)) }
        var status = Z_OK
        gzerror(file, &status)
        guard count >= 0, status == Z_OK else { throw DictionaryError.damaged }
        return count == 0 ? nil : part.prefix(Int(count))
    }
}
