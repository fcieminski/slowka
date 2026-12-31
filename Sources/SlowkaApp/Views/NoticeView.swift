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
                let title = current(word).isLearned ? "Masz już to słowo w „Umiem”" : "Masz już to słowo"
                card(word, title: gainedSentence ? "\(title), dopisano zdanie" : title, canUndo: false)
            case .failure(let message):
                header {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.primary, COLORS.REVIEW)
                }
            }
        }
        .modifier(FloatingCard(width: LAYOUT.WIDTH))
    }

    private func missingMeaning(of word: Word) -> String {
        model.hasDictionary(word.language) || !model.dictionaries.canAdd(word.language)
            ? "Nie ma w słowniku. Wpisz znaczenie w oknie \(APP.NAME)."
            : "Nie masz słownika: \(Languages.name(word.language)). Dodasz go w oknie \(APP.NAME)."
    }

    private func current(_ announced: Word) -> Word { model.word(announced.id) ?? announced }

    private func header(@ViewBuilder _ content: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            content()
            Spacer()
            CloseButton(close: close)
        }
    }

    private func card(_ announced: Word, title: String, canUndo: Bool) -> some View {
        let word = current(announced)
        return VStack(alignment: .leading, spacing: 10) {
            header {
                Image(systemName: word.needsReview ? "questionmark.circle.fill" : "checkmark.circle.fill")
                    .foregroundStyle(word.needsReview ? COLORS.REVIEW : .green)
                Text(word.needsReview ? "\(title). Sprawdź język" : title)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            RubyText(word: word, size: LAYOUT.HEADWORD_FONT_SIZE)
            Text(word.meaning.isEmpty ? missingMeaning(of: word) : word.meaning)
                .lineLimit(LAYOUT.MAX_MEANING_LINES)
                .foregroundStyle(word.meaning.isEmpty ? .secondary : .primary)
            HStack {
                Button("Pokaż") { open(word) }
                Button("Odsłuchaj") { model.speak(word) }
                Spacer()
                if canUndo {
                    Button("Cofnij") {
                        model.delete([word])
                        close()
                    }
                } else if word.isLearned {
                    Button("Przywróć do nauki") { model.setLearned(false, for: [word]) }
                }
            }
            .controlSize(.small)
        }
    }
}
