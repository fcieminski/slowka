import SwiftUI
import WordModel

struct EntryButton: View {
    let entry: LexiconEntry
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(entry.headword)
                    .font(.headword(entry.language, size: LAYOUT.HEADWORD_FONT_SIZE))
                if !entry.reading.isEmpty {
                    Text(entry.reading)
                        .font(.reading(size: LAYOUT.READING_FONT_SIZE))
                        .foregroundStyle(COLORS.ACCENT)
                }
                Text(entry.senses.joined(separator: "; "))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Spacer(minLength: 0)
                Text(entry.partOfSpeech)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .modifier(HoverHighlight(highlight: .quaternary.opacity(LAYOUT.HOVERED_OPACITY), corner: LAYOUT.CORNER))
        }
        .buttonStyle(.plain)
    }
}
