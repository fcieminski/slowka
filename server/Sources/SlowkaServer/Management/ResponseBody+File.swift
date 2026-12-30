import Foundation
import Hummingbird
import NIOCore

extension ResponseBody {
    init(file: FileHandle) throws {
        let size = Int(try file.seekToEnd())
        try file.seek(toOffset: 0)
        self.init(contentLength: size) { writer in
            defer { try? file.close() }
            while let part = try file.read(upToCount: MANAGEMENT.ARCHIVE_PART_IN_BYTES), !part.isEmpty {
                try await writer.write(ByteBuffer(bytes: part))
            }
            try await writer.finish(nil)
        }
    }
}
