public struct WordField: Sendable {
    public let text: @Sendable (Word) -> String
    public let copy: @Sendable (Word, inout Word) -> Void

    init(_ path: WritableKeyPath<Word, String> & Sendable) {
        text = { $0[keyPath: path] }
        copy = { $1[keyPath: path] = $0[keyPath: path] }
    }

    init<Value: RawRepresentable<String> & Sendable>(_ path: WritableKeyPath<Word, Value> & Sendable) {
        text = { $0[keyPath: path].rawValue }
        copy = { $1[keyPath: path] = $0[keyPath: path] }
    }
}
