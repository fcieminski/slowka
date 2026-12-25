import Capture
import SwiftUI

struct AddWordView: View {
    let model: AppModel
    @Binding var isPresented: Bool
    @State private var text = ""
    @State private var sentence = ""

    private var canAdd: Bool { !text.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Słowo, np. 図書館", text: $text)
            TextField("Zdanie (niekonieczne)", text: $sentence, axis: .vertical)
                .lineLimit(LAYOUT.SENTENCE_LINES)
            HStack {
                Spacer()
                Button("Dodaj", action: add)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canAdd)
            }
        }
        .textFieldStyle(.roundedBorder)
        .padding(16)
        .frame(width: LAYOUT.WIDTH)
        .onSubmit(add)
    }

    private func add() {
        guard canAdd else { return }
        isPresented = false
        model.capture(Selection(text: text, context: sentence))
    }
}
