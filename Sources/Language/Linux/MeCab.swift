import CMeCab
import Foundation
import Synchronization

final class MeCab: Sendable {
    static let loaded = Result { try MeCab() }

    private let tagger: Mutex<OpaquePointer>

    private init() throws {
        guard let tagger = mecab_new2("") else { throw MeCabError() }
        self.tagger = Mutex(tagger)
    }

    func morphemes(in text: String) -> [Morpheme] {
        var morphemes: [Morpheme] = []
        var rest = text.unicodeScalars[...]
        while !rest.isEmpty {
            let part = rest.prefix(MECAB_LIMITS.TEXT_IN_CODE_POINTS)
            morphemes += self.morphemes(in: Substring(part), of: text)
            rest = rest[part.endIndex...]
        }
        return morphemes
    }

    private func morphemes(in part: Substring, of text: String) -> [Morpheme] {
        let bytes = Array(part.utf8)
        return tagger.withLock { tagger in
            bytes.withUnsafeBytes { buffer in
                let start = buffer.bindMemory(to: CChar.self).baseAddress
                var morphemes: [Morpheme] = []
                var next = mecab_sparse_tonode2(tagger, start, buffer.count)
                var position = 0
                while let node = next?.pointee {
                    let end = position + Int(node.rlength)
                    if node.length > 0 { morphemes.append(Morpheme(node, endingAt: end, from: part.startIndex, in: text)) }
                    position = end
                    next = UnsafePointer(node.next)
                }
                return morphemes
            }
        }
    }
}
