import SwiftUI
import WordModel

struct WordSpellingForm: View {
    let model: AppModel
    let word: Word

    private var spokenForm: Binding<SpokenForm> {
        Binding {
            word.spokenForm
        } set: { form in
            model.change(word) { $0.spokenForm = form }
        }
    }

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 8) {
            GridRow {
                FieldLabel(title: "Słowo")
                CommitField(prompt: "Słowo", value: word.headword) { value in
                    if !value.isEmpty { model.change(word) { $0.headword = value } }
                }
            }
            if word.language == LANGUAGE_CODES.JAPANESE {
                GridRow {
                    FieldLabel(title: "Czytanie")
                    CommitField(
                        prompt: "Czytanie hiraganą", value: word.reading, font: .reading(size: LAYOUT.READING_FONT_SIZE)
                    ) { value in
                        model.change(word) { $0.reading = value }
                    }
                }
                GridRow {
                    FieldLabel(title: "Głos czyta")
                    Picker("Głos czyta", selection: spokenForm) {
                        Text("zapis \(word.headword)")
                            .tag(SpokenForm.written)
                        Text("czytanie \(word.reading)")
                            .tag(SpokenForm.reading)
                    }
                    .labelsHidden()
                    .fixedSize()
                    .disabled(word.reading.isEmpty)
                }
            }
        }
    }
}
