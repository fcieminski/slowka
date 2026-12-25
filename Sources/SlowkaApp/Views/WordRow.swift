import Language
import SwiftUI
import WordModel

struct WordRow: View {
    let word: Word
    let showsLanguage: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(word.headword)
                    .font(.headword(word.language, size: LAYOUT.HEADWORD_FONT_SIZE))
                    .foregroundStyle(Color(nsColor: .labelColor))
                    .lineLimit(1)
                if !word.reading.isEmpty {
                    Text(word.reading)
                        .font(.reading(size: LAYOUT.READING_FONT_SIZE))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                if showsLanguage {
                    Text(Languages.name(word.language))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if word.needsReview {
                    Circle()
                        .fill(COLORS.REVIEW)
                        .frame(width: LAYOUT.REVIEW_DOT_SIZE, height: LAYOUT.REVIEW_DOT_SIZE)
                        .help("Język do sprawdzenia")
                        .accessibilityLabel("Język do sprawdzenia")
                }
            }
            Text(word.meaning.isEmpty ? "Brak znaczenia" : word.meaning.replacing("\n", with: "; "))
                .font(.callout)
                .foregroundStyle(Color(nsColor: word.meaning.isEmpty ? .tertiaryLabelColor : .secondaryLabelColor))
                .lineLimit(1)
        }
        .padding(.vertical, 3)
    }
}
