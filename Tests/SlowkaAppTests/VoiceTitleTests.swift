import AVFoundation
import Testing
import WordModel

@testable import SlowkaApp
@testable import Speech

struct VoiceTitleTests {
    @Test(arguments: [
        ("Kyoko", AVSpeechSynthesisVoiceQuality.default, "Kyoko"),
        ("Kyoko", .enhanced, "Kyoko (lepsza jakość)"),
        ("Ava", .premium, "Ava (najlepsza jakość)"),
        ("Ewa (premium)", .premium, "Ewa (premium)"),
    ])
    func titleSaysHowGoodVoiceIs(name: String, quality: AVSpeechSynthesisVoiceQuality, title: String) {
        #expect(Voice(id: name, name: name, quality: quality).title == title)
    }

    @Test(arguments: [("ja", "日本語"), ("en", "English"), ("pl", "polski")])
    func sampleOfVoiceIsNameOfItsLanguage(code: String, name: String) {
        #expect(Languages.nativeName(code) == name)
    }
}
