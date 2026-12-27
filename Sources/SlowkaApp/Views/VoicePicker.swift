import Speech
import SwiftUI

struct VoicePicker: View {
    let model: AppModel
    let language: String

    var body: some View {
        let voices = Speaker.voices(for: language)
        if let best = voices.first {
            Picker("Głos", selection: chosenVoice(among: voices)) {
                Text("Automatycznie: \(best.title)")
                    .tag(Voice.ID?.none)
                Divider()
                ForEach(voices) { voice in
                    Text(voice.title)
                        .tag(Optional(voice.id))
                }
            }
            .labelsHidden()
            .fixedSize()
            Button("Odsłuchaj głos", systemImage: "speaker.wave.2.fill") { model.speakSample(in: language) }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
        } else {
            Text("brak głosu")
                .foregroundStyle(.secondary)
        }
    }

    private func chosenVoice(among voices: [Voice]) -> Binding<Voice.ID?> {
        Binding {
            voices.first { $0.id == model.settings.voices[language] }?.id
        } set: { id in
            model.changeCards { $0.voices[language] = id }
        }
    }
}
