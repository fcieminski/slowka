import WordModel

struct MarkedSentence {
    let pieces: [SentencePiece]
    let word: [RubySegment]
    let hasFurigana: Bool

    var highlighted: String { html(word: segments) }
    var withGap: String { pieces.contains(where: \.isWord) ? html { _ in Self.GAP } : "" }

    private func html(word: ([RubySegment]) -> String) -> String {
        pieces.map { $0.isWord ? "<b>\(word($0.segments))</b>" : segments($0.segments) }.joined()
    }

    private func segments(_ segments: [RubySegment]) -> String {
        segments.map { segment in
            guard hasFurigana, !segment.ruby.isEmpty else { return segment.base.html }
            let mark = tellsReadingOfWord(segment) ? " class=\"\(Self.ANSWER)\"" : ""
            return "<ruby\(mark)>\(segment.base.html)<rt>\(segment.ruby.html)</rt></ruby>"
        }
        .joined()
    }

    private func tellsReadingOfWord(_ segment: RubySegment) -> Bool {
        word.contains { !$0.ruby.isEmpty && segment.base.contains($0.base) && segment.ruby.contains($0.ruby) }
    }
}
