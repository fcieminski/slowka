import SwiftUI
import WordModel

struct WordSentenceView: View {
    let model: AppModel
    let word: Word
    @State private var isEditing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                FieldLabel(title: "Zdanie")
                if !word.sentence.isEmpty {
                    Button(isEditing ? "Gotowe" : "Zmień") { isEditing.toggle() }
                        .buttonStyle(.link)
                        .font(.caption)
                }
            }
            if word.sentence.isEmpty || isEditing {
                CommitField(prompt: "Wklej albo wpisz zdanie z tym słowem", value: word.sentence) { value in
                    model.change(word) { $0.sentence = value }
                }
            } else {
                Text(SentenceHighlight.text(word, places: model.builder.places(of: word)))
                    .font(.sentence(word.language))
                    .lineSpacing(7)
                    .textSelection(.enabled)
            }
        }
    }
}
