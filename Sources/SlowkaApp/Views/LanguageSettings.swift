import AVFoundation
import SwiftUI
import WordModel

struct LanguageSettings: View {
    let model: AppModel
    @State private var voiceListChanges = 0
    @State private var isAddingDictionary = false

    var body: some View {
        Form {
            Section {
                ForEach(model.settings.userLanguages, id: \.self, content: row)
                Button("Dodaj słownik…") { isAddingDictionary = true }
            } header: {
                Text("Twoje słowniki")
            } footer: {
                Text(TEXTS.ONLY_THESE)
                    .foregroundStyle(.secondary)
            }
            Section {
                LabeledContent {
                    Button("Otwórz…") { NSWorkspace.shared.open(SYSTEM_SETTINGS.VOICES) }
                } label: {
                    Text("Bardziej naturalne głosy")
                    Text(
                        "Są bezpłatne i pobiera je system. Kliknij ⓘ przy głosie systemowym, wybierz język i pobierz głos z dopiskiem Premium albo Enhanced (rozszerzony). Ustawienie „Automatycznie” samo wybierze najlepszy."
                    )
                }
            }
        }
        .formStyle(.grouped)
        .sheet(isPresented: $isAddingDictionary) { DictionaryPicker(model: model) }
        .onReceive(NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification)) { _ in
            voiceListChanges += 1
        }
    }

    private func row(_ code: String) -> some View {
        HStack {
            Text(Languages.title(code))
            Spacer()
            if !model.dictionaries.has(code) {
                let canAdd = model.dictionaries.canAdd(code)
                Text(canAdd ? TEXTS.NOT_INSTALLED : TEXTS.NOT_AVAILABLE)
                    .foregroundStyle(COLORS.REVIEW)
                if canAdd { DictionaryButton(model: model, language: code) }
            }
            VoicePicker(model: model, language: code)
                .id(voiceListChanges)
            Button("Usuń", systemImage: "minus.circle") { model.removeDictionary(code) }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .disabled(model.settings.userLanguages.count == 1 || model.dictionaries.downloading.contains(code))
        }
    }
}
