import SwiftUI
import WordModel

struct SelectionView: View {
    let model: AppModel
    let words: [Word]
    let export: ([Word]) -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Zaznaczono \(PolishCount.words(words.count))", systemImage: "checklist")
        } actions: {
            HStack {
                LearnedButton(model: model, words: words)
                    .keyboardShortcut(SHORTCUTS.LEARNED)
                Button("Eksportuj do Anki…", systemImage: "square.and.arrow.up") { export(words) }
                Button("Usuń", systemImage: "trash", role: .destructive) { model.delete(words) }
            }
            .fixedSize()
        }
    }
}
