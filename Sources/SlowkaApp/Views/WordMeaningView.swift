import SwiftUI
import Translation
import WordModel

struct WordMeaningView: View {
    let model: AppModel
    let word: Word
    @State private var translation: TranslationSession.Configuration?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                FieldLabel(title: "Znaczenie")
                if word.meaningSource == .machineTranslation {
                    Text("tłumaczenie maszynowe")
                        .font(.caption)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: .capsule)
                }
            }
            CommitField(
                prompt: "Wpisz znaczenie po polsku",
                value: word.meaning,
                font: .title3,
                isSuggestion: word.meaningSource == .machineTranslation,
                commit: saveMeaning)
            if word.meaning.isEmpty {
                HStack {
                    if !model.hasDictionary(word.language), model.dictionaries.canAdd(word.language) { addDictionaryButton }
                    if word.language != LANGUAGE_CODES.POLISH {
                        Button("Przetłumacz", systemImage: "translate", action: startTranslation)
                            .help("Tłumaczenie Apple. Za pierwszym razem macOS zapyta o pobranie pakietu języka.")
                    }
                }
            }
            let others = otherEntries
            if !others.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    FieldLabel(
                        title: word.meaningSource == .dictionary
                            ? "Inne hasła, kliknij, żeby zamienić" : "Hasła ze słownika, kliknij, żeby użyć"
                    )
                    .padding(.top, 6)
                    ForEach(others.prefix(LAYOUT.MAX_OTHER_ENTRIES)) { entry in
                        EntryButton(entry: entry) { model.update(model.builder.applying(entry, to: word)) }
                    }
                }
            }
        }
        .translationTask(translation) { session in
            nonisolated(unsafe) let session = session
            guard let result = try? await session.translate(word.headword) else { return }
            model.setMachineTranslation(result.targetText, for: word)
        }
    }

    private var addDictionaryButton: some View {
        Button("Dodaj słownik (\(Languages.name(word.language)))", systemImage: "books.vertical") {
            Task { await model.addDictionary(word.language) }
        }
        .disabled(model.dictionaries.downloading.contains(word.language))
    }

    private var otherEntries: [LexiconEntry] {
        model.builder.entries(for: word).filter {
            model.builder.applying($0, to: word).meaning != word.meaning || $0.headword != word.headword
        }
    }

    private func saveMeaning(_ meaning: String) {
        model.change(word) {
            $0.meaning = meaning
            $0.meaningSource = meaning.isEmpty ? .none : .user
        }
    }

    private func startTranslation() {
        var next = TranslationSession.Configuration(
            source: Locale.Language(identifier: word.language), target: MachineTranslator.TARGET)
        if next == translation { next.invalidate() }
        translation = next
    }
}
