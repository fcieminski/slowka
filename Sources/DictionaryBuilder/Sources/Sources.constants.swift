import Foundation

extension LineFile {
    static let LINE_END = UInt8(ascii: "\n")
    static let MAX_CHUNKS_AT_ONCE = ProcessInfo.processInfo.activeProcessorCount * 2
}

extension ChunkReader {
    static let PART_SIZE = 1 << 20
}

extension SourceFolder {
    static let MAZUREK_PREFIX = "word2.xml_"
    static let MAZUREK_FILE_COUNT = 32
}
