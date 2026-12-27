import AppKit
import Speech
import TestSupport
import Testing

@testable import SlowkaApp

extension TypingTests {
    @Suite(.enabled(if: TestDictionary.IS_BUILT, "\(TestDictionary.HOW_TO_BUILD)"))
    struct VoicePickerTests {
        private let folder = TemporaryFolder()

        @Test func automaticVoiceCanBeChosenAgain() async throws {
            let model = try AppModel.forTests(in: folder)
            let voice = try #require(Speaker.voices(for: "en").last)
            model.settings.voices = ["en": voice.id]
            let window = try await TypingWindow(VoicePicker(model: model, language: "en"))
            let popUp = try #require(window.views(NSPopUpButton.self).first)
            #expect(popUp.titleOfSelectedItem == voice.title)
            popUp.menu?.performActionForItem(at: 0)
            #expect(model.settings.voices.isEmpty)
            #expect(model.settings.anki.changedAt > Date(timeIntervalSinceNow: -5))
        }

        @Test func removedVoiceIsShownAsAutomatic() async throws {
            let model = try AppModel.forTests(in: folder)
            let best = try #require(Speaker.voices(for: "en").first)
            model.settings.voices = ["en": "no.such.voice"]
            let window = try await TypingWindow(VoicePicker(model: model, language: "en"))
            let popUp = try #require(window.views(NSPopUpButton.self).first)
            #expect(popUp.titleOfSelectedItem == "Automatycznie: \(best.title)")
        }
    }
}
