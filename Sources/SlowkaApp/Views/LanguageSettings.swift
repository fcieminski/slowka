import WordModel
import Speech
import SwiftUI

struct LanguageSettings: View {
    @Bindable var model: AppModel

    var body: some View {
        Form {
            Section {
                ForEach(model.settings.userLanguages, id: \.self, content: row)
                Menu("Dodaj język") {
                    ForEach(model.otherLanguages, id: \.self) { code in
                        Button(Languages.title(code)) { model.settings.userLanguages.append(code) }
                    }
                }
                .fixedSize()
            } header: {
                Text("Języki, z których zapisujesz słowa")
            } footer: {
                Text(
                    "Gdy słowo pasuje do kilku języków, wygrywa język z tej listy. Lepsze głosy pobierzesz w Ustawieniach systemu: Dostępność, Treści czytane na głos."
                )
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private func row(_ code: String) -> some View {
        HStack {
            Text(Languages.title(code))
            Spacer()
            voicePicker(code)
            Button("Usuń", systemImage: "minus.circle") { model.settings.userLanguages.removeAll { $0 == code } }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .disabled(model.settings.userLanguages.count == 1)
        }
    }

    @ViewBuilder private func voicePicker(_ code: String) -> some View {
        let voices = Speaker.voices(for: code)
        if let best = voices.first {
            Picker("Głos", selection: chosenVoice(code, best: best)) {
                ForEach(voices) { voice in
                    Text(voice.isEnhanced ? "\(voice.name) (lepsza jakość)" : voice.name)
                        .tag(voice.id)
                }
            }
            .labelsHidden()
            .fixedSize()
        } else {
            Text("brak głosu")
                .foregroundStyle(.secondary)
        }
    }

    private func chosenVoice(_ code: String, best: Voice) -> Binding<Voice.ID> {
        Binding {
            model.settings.voices[code] ?? best.id
        } set: { id in
            model.changeCards { $0.voices[code] = id }
        }
    }
}
