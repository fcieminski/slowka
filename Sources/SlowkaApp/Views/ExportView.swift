import AnkiExport
import AppKit
import Language
import SwiftUI
import WordModel

struct ExportView: View {
    let model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var chosen: Set<String> = []
    @State private var stage = Stage.options
    @State private var task: Task<Void, Never>?

    private var words: [Word] { model.words.filter { chosen.contains($0.language) } }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Eksport do Anki")
                .font(.title2.weight(.semibold))
            switch stage {
            case .options: options
            case .working(let done): progress(done)
            case .finished(let outcome, let file): finished(outcome, file)
            case .failed(let message): failed(message)
            }
        }
        .padding(24)
        .frame(width: LAYOUT.WIDTH)
        .tint(COLORS.ACCENT)
        .onAppear { chosen = Set(model.languages) }
        .onDisappear { task?.cancel() }
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 6) {
                FieldLabel(title: "Języki")
                ForEach(model.languages, id: \.self) { code in
                    Toggle(isOn: isChosen(code)) {
                        let count = Text("\(model.count(in: .language(code)))")
                            .foregroundStyle(.secondary)
                        Text("\(Languages.title(code))  \(count)")
                    }
                }
            }
            VStack(alignment: .leading, spacing: 6) {
                FieldLabel(title: "Na kartach")
                Toggle("Furigana nad kanji", isOn: option(\.furigana))
                Toggle("Wymowa na odwrocie", isOn: option(\.audio))
                Toggle("Zdanie", isOn: option(\.sentence))
                Toggle("Druga karta: znaczenie → słowo", isOn: option(\.reverseCard))
            }
            Text("Ponowny eksport aktualizuje karty w Anki. Postępy nauki zostają.")
                .font(.callout)
                .foregroundStyle(.secondary)
            HStack {
                Spacer()
                cancelButton
                Button("Zapisz plik…", action: chooseFile)
                    .keyboardShortcut(.defaultAction)
                    .disabled(words.isEmpty)
            }
        }
    }

    private var cancelButton: some View {
        Button("Anuluj", role: .cancel) { dismiss() }
            .keyboardShortcut(.cancelAction)
    }

    @ViewBuilder private func progress(_ done: Int) -> some View {
        ProgressView(value: Double(done), total: Double(max(words.count, 1))) {
            Text("Przygotowuję karty: \(done) z \(words.count)")
        }
        HStack {
            Spacer()
            cancelButton
        }
    }

    @ViewBuilder private func failed(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
        HStack {
            Spacer()
            Button("Wróć") { stage = .options }
                .keyboardShortcut(.defaultAction)
        }
    }

    @ViewBuilder private func finished(_ outcome: AnkiExporter.Outcome, _ file: URL) -> some View {
        Label(
            "Zapisano \(PolishCount.words(outcome.count)) do pliku „\(file.lastPathComponent)”.",
            systemImage: "checkmark.circle.fill"
        )
        .foregroundStyle(.primary, .green)
        if !outcome.withoutVoice.isEmpty {
            let languages = Set(outcome.withoutVoice.map { Languages.name($0.language) }).sorted()
            Text("Bez wymowy: \(languages.joined(separator: ", ")). Na tym Macu nie ma głosu dla tych języków.")
                .foregroundStyle(.secondary)
        }
        if !outcome.unreadable.isEmpty {
            let words = outcome.unreadable.map { "\($0.headword) (\(Languages.name($0.language)))" }
            Text(
                "Głos nie umiał przeczytać: \(words.joined(separator: ", ")). Sprawdź, czy te słowa mają ustawiony właściwy język."
            )
            .foregroundStyle(.secondary)
            .lineLimit(LAYOUT.MAX_LINES_OF_UNREADABLE_WORDS)
        }
        HStack {
            Button("Pokaż w Finderze") { NSWorkspace.shared.activateFileViewerSelecting([file]) }
            Spacer()
            Button("Zamknij") { dismiss() }
            Button("Otwórz w Anki") {
                NSWorkspace.shared.open(file)
                dismiss()
            }
            .keyboardShortcut(.defaultAction)
        }
    }

    private func isChosen(_ code: String) -> Binding<Bool> {
        Binding {
            chosen.contains(code)
        } set: { isChosen in
            if isChosen {
                chosen.insert(code)
            } else {
                chosen.remove(code)
            }
        }
    }

    private func option(_ path: WritableKeyPath<AnkiOptions, Bool>) -> Binding<Bool> {
        Binding {
            model.settings.anki[keyPath: path]
        } set: { isOn in
            model.changeCards { $0.anki[keyPath: path] = isOn }
        }
    }

    private func chooseFile() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [PACKAGE.FILE_TYPE]
        panel.nameFieldStringValue = PACKAGE.FILE_NAME
        if panel.runModal() == .OK, let file = panel.url { export(words, to: file) }
    }

    private func export(_ words: [Word], to file: URL) {
        let exporter = AnkiExporter(
            builder: model.builder, speaker: model.speaker, options: model.settings.anki, voices: model.settings.voices)
        stage = .working(done: 0)
        task = Task {
            do {
                let outcome = try await exporter.export(words, to: file) { stage = .working(done: $0) }
                stage = .finished(outcome, file: file)
            } catch is CancellationError {
            } catch {
                stage = .failed(error.localizedDescription)
            }
        }
    }
}
