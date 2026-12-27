import AVFoundation
import SwiftUI
import WordModel

struct LanguageSettings: View {
    @Bindable var model: AppModel
    @State private var voiceListChanges = 0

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
                Text("Gdy słowo pasuje do kilku języków, wygrywa język z tej listy.")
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
        .onReceive(NotificationCenter.default.publisher(for: AVSpeechSynthesizer.availableVoicesDidChangeNotification)) { _ in
            voiceListChanges += 1
        }
    }

    private func row(_ code: String) -> some View {
        HStack {
            Text(Languages.title(code))
            Spacer()
            VoicePicker(model: model, language: code)
                .id(voiceListChanges)
            Button("Usuń", systemImage: "minus.circle") { model.settings.userLanguages.removeAll { $0 == code } }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                .disabled(model.settings.userLanguages.count == 1)
        }
    }
}
