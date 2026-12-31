import SwiftUI
import WordModel

struct DictionaryButton: View {
    let model: AppModel
    let language: String

    var body: some View {
        if model.dictionaries.downloading.contains(language) {
            ProgressView()
                .controlSize(.small)
                .accessibilityLabel("Dodawanie słownika (\(Languages.name(language)))")
        } else if model.hasDictionary(language) {
            Image(systemName: "checkmark")
                .foregroundStyle(COLORS.ACCENT)
                .accessibilityLabel("Dodany")
        } else {
            Button("Dodaj") { Task { await model.addDictionary(language) } }
                .accessibilityLabel("Dodaj słownik (\(Languages.name(language)))")
        }
    }
}
