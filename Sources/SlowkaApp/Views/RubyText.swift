import Language
import SwiftUI
import WordModel

struct RubyText: View {
    let segments: [RubySegment]
    let language: String
    let size: CGFloat

    init(word: Word, size: CGFloat) {
        segments = JapaneseReading.ruby(headword: word.headword, reading: word.reading)
        language = word.language
        self.size = size
    }

    private var text: String { segments.map(\.base).joined() }
    private var hasRuby: Bool { segments.contains { !$0.ruby.isEmpty } }

    var body: some View {
        if hasRuby {
            withRuby
        } else {
            Text(text)
                .font(.headword(language, size: size))
        }
    }

    private var withRuby: some View {
        HStack(alignment: .lastTextBaseline, spacing: 0) {
            ForEach(Array(segments.enumerated()), id: \.offset) { _, segment in
                VStack(spacing: size * LAYOUT.RUBY_GAP_IN_BASE_SIZES) {
                    Text(segment.ruby.isEmpty ? " " : segment.ruby)
                        .font(.reading(size: size * LAYOUT.RUBY_SIZE_IN_BASE_SIZES))
                        .foregroundStyle(COLORS.ACCENT)
                    Text(segment.base)
                        .font(.headword(language, size: size))
                }
                .fixedSize()
            }
        }
        .accessibilityElement()
        .accessibilityLabel(text)
    }
}
