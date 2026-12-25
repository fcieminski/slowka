import Language
import SwiftUI
import WordModel

struct NoticeView: View {
    let notice: Notice
    let model: AppModel
    let open: (Word) -> Void
    let close: () -> Void

    var body: some View {
        Group {
            switch notice {
            case .added(let word):
                card(word, title: "Dodano do zakładki: \(Languages.name(word.language))", canUndo: true)
            case .known(let word, let gainedSentence):
                card(word, title: gainedSentence ? "Masz już to słowo, dopisano zdanie" : "Masz już to słowo", canUndo: false)
            case .failure(let message):
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.primary, COLORS.REVIEW)
            }
        }
        .modifier(FloatingCard(width: LAYOUT.WIDTH))
    }

    private func card(_ announced: Word, title: String, canUndo: Bool) -> some View {
        let word = model.word(announced.id) ?? announced
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: word.needsReview ? "questionmark.circle.fill" : "checkmark.circle.fill")
                    .foregroundStyle(word.needsReview ? COLORS.REVIEW : .green)
                Text(word.needsReview ? "\(title). Sprawdź język" : title)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            RubyText(word: word, size: LAYOUT.HEADWORD_FONT_SIZE)
            Text(word.meaning.isEmpty ? "Nie ma w słowniku. Wpisz znaczenie w oknie Słówek." : word.meaning)
                .lineLimit(LAYOUT.MAX_MEANING_LINES)
                .foregroundStyle(word.meaning.isEmpty ? .secondary : .primary)
            HStack {
                Button("Pokaż") { open(word) }
                Button("Odsłuchaj") { model.speak(word) }
                Spacer()
                if canUndo {
                    Button("Cofnij") {
                        model.delete(word)
                        close()
                    }
                }
            }
            .controlSize(.small)
        }
    }
}
