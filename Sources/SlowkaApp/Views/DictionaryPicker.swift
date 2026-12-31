import SwiftUI
import WordModel

struct DictionaryPicker: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Dodaj słownik")
                .font(.headline)
            Text(TEXTS.EXPLANATION)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            TextField("Szukaj języka", text: $searchText)
                .textFieldStyle(.roundedBorder)
            List(shown, id: \.self, rowContent: row)
                .listStyle(.bordered)
            HStack {
                Spacer()
                Button("Gotowe") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: LAYOUT.SIZE.width, height: LAYOUT.SIZE.height)
    }

    private var shown: [String] {
        Languages.sortedByName(
            model.dictionaries.languages.filter {
                searchText.isEmpty || Languages.name($0).localizedStandardContains(searchText)
            })
    }

    private func row(_ language: String) -> some View {
        HStack {
            Text(Languages.title(language))
            Spacer()
            Text(
                model.dictionaries.has(language) ? TEXTS.INSTALLED : PolishCount.words(model.dictionaries.wordCount(of: language))
            )
            .foregroundStyle(.secondary)
            DictionaryButton(model: model, language: language)
                .frame(width: LAYOUT.BUTTON_WIDTH, alignment: .trailing)
        }
    }
}
