import Foundation
import Speech
import TestSupport
import Testing

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct VoicePickerTests {
    private let folder = TemporaryFolder()

    @Test func automaticVoiceCanBeChosenAgain() throws {
        let model = try AppModel.forTests(in: folder)
        let voices = Speaker.voices(for: "en")
        let voice = try #require(voices.last)
        model.settings.voices = ["en": voice.id]
        let chosen = VoicePicker(model: model, language: "en").chosenVoice(among: voices)
        #expect(chosen.wrappedValue == voice.id)
        chosen.wrappedValue = nil
        #expect(chosen.wrappedValue == nil)
        #expect(model.settings.voices.isEmpty)
        #expect(model.settings.anki.changedAt > Date(timeIntervalSinceNow: -5))
    }

    @Test func removedVoiceIsShownAsAutomatic() throws {
        let model = try AppModel.forTests(in: folder)
        model.settings.voices = ["en": "no.such.voice"]
        let picker = VoicePicker(model: model, language: "en")
        #expect(picker.chosenVoice(among: Speaker.voices(for: "en")).wrappedValue == nil)
    }
}
