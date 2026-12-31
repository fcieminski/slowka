import Foundation

enum LineFile {
    static func map<Value: Sendable>(
        _ file: URL, _ transform: @escaping @Sendable (Data) throws -> Value?
    ) async throws -> [Value] {
        let reader = try ChunkReader(file)
        return try await withThrowingTaskGroup(of: (Int, [Value]).self) { group in
            var results: [[Value]] = []
            for _ in 0..<MAX_CHUNKS_AT_ONCE {
                if let chunk = try reader.next() { add(chunk, to: &group, &results, transform) }
            }
            while let (index, values) = try await group.next() {
                results[index] = values
                if let chunk = try reader.next() { add(chunk, to: &group, &results, transform) }
            }
            return results.flatMap(\.self)
        }
    }

    private static func add<Value: Sendable>(
        _ chunk: Data, to group: inout ThrowingTaskGroup<(Int, [Value]), any Error>, _ results: inout [[Value]],
        _ transform: @escaping @Sendable (Data) throws -> Value?
    ) {
        let index = results.count
        results.append([])
        group.addTask { (index, try chunk.split(separator: LINE_END).compactMap(transform)) }
    }
}
