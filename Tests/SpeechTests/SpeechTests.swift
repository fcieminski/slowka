import AVFoundation
import Foundation
import Testing
import TestSupport
@testable import Speech

@MainActor struct SpeakerTests {
    private let folder = TemporaryFolder()
    private var cache: URL { folder.url.appending(path: "recordings") }

    private func samples(_ file: URL) throws -> (samples: [Float], sampleRate: Double) {
        let audio = try AVAudioFile(forReading: file)
        let buffer = try #require(
            AVAudioPCMBuffer(pcmFormat: audio.processingFormat, frameCapacity: AVAudioFrameCount(audio.length)))
        try audio.read(into: buffer)
        return (
            Array(UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength))),
            audio.processingFormat.sampleRate
        )
    }

    @Test func recordingsOfDifferentVoicesAreEquallyLoud() async throws {
        let speaker = Speaker(cache: cache)
        var loudness: [Double] = []
        for (language, word) in [("ja", "学校"), ("en-US", "school"), ("en-GB", "school"), ("pl", "szkoła")] {
            let file = try await speaker.record(word, language: language)
            #expect(file.lastPathComponent.wholeMatch(of: /[a-z0-9]+\.mp3/) != nil)
            let (samples, sampleRate) = try samples(file)
            #expect(samples.prefix(Int(sampleRate * 0.075)).allSatisfy { abs($0) < 0.002 }, "there is silence at the beginning")
            #expect(samples.map(abs).max()! < 0.99, "the recording is not clipped")
            let speech = samples.dropFirst(Int(sampleRate * 0.08))
            loudness.append(10 * log10(speech.reduce(0) { $0 + Double($1 * $1) } / Double(speech.count)))
        }
        #expect(loudness.min()! > -25, "no recording is quiet")
        #expect(loudness.max()! - loudness.min()! < 3)
    }

    @Test func secondRecordingOfSameWordComesFromFile() async throws {
        let first = try await Speaker(cache: cache).record("cat", language: "en")
        try Data("marker".utf8).write(to: first)
        let second = try await Speaker(cache: cache).record("cat", language: "en")
        #expect(second == first)
        #expect(try Data(contentsOf: second) == Data("marker".utf8))
        #expect(try await Speaker(cache: cache).record("Cat", language: "en") != first)
    }

    @Test(arguments: ["", " ", "。"])
    func textWithoutSpeechGivesErrorAndNoFile(text: String) async throws {
        await #expect(throws: SpeechError.self) { try await Speaker(cache: cache).record(text, language: "ja") }
        #expect(!FileManager.default.fileExists(atPath: cache.path))
    }

    @Test(.timeLimit(.minutes(1))) func textLikeHTMLTagDoesNotHangRecording() async throws {
        let speaker = Speaker(cache: cache)
        for text in ["<br>cat", "<<b>", "cat</b>", "cat"] { _ = try await speaker.record(text, language: "en") }
    }

    @Test func cancelledRecordingLeavesNoFile() async throws {
        let speaker = Speaker(cache: cache)
        let recording = Task { try await speaker.record("a very long sentence that takes a while to say", language: "en") }
        await Task.yield()
        recording.cancel()
        await #expect(throws: CancellationError.self) { try await recording.value }
        #expect(!FileManager.default.fileExists(atPath: cache.path))
    }

    @Test func removedVoiceIsReplacedByBestOneForLanguage() async throws {
        let speaker = Speaker(cache: cache)
        #expect(try await speaker.record("cat", language: "en", voice: "no.such.voice") == speaker.record("cat", language: "en"))
    }

    @Test func missingVoiceIsReportedWithPolishNameOfLanguage() {
        #expect(SpeechError.noVoice(language: "cs").errorDescription == "Na tym Macu nie ma głosu dla języka „czeski”.")
    }

    @Test func languageWithoutVoiceGivesError() async {
        #expect(throws: SpeechError.self) { try Speaker(cache: cache).speak("salve", language: "la") }
        #expect(Speaker.voices(for: "la").isEmpty)
    }
}

private final class MadeUpVoice: AVSpeechSynthesisVoice, @unchecked Sendable {
    private let madeUp: (identifier: String, language: String, quality: AVSpeechSynthesisVoiceQuality)

    init(_ identifier: String, _ language: String, _ quality: AVSpeechSynthesisVoiceQuality) {
        madeUp = (identifier, language, quality)
        super.init()
    }

    required init?(coder: NSCoder) { nil }

    override var identifier: String { madeUp.identifier }
    override var language: String { madeUp.language }
    override var quality: AVSpeechSynthesisVoiceQuality { madeUp.quality }
    override var voiceTraits: Traits { [] }
}

struct VoiceTests {
    @Test(arguments: [("en", "en-US"), ("es", "es-ES"), ("pt", "pt-BR"), ("fr", "fr-FR"), ("ja", "ja-JP"), ("pl", "pl-PL")])
    func naturalVoiceOfMainVariantIsFirst(language: String, variant: String) throws {
        let first = try #require(Speaker.voices(for: language).first { $0.quality == .default })
        #expect(AVSpeechSynthesisVoice(identifier: first.id)?.language == variant)
        #expect(first.id.hasPrefix("com.apple.voice."))
    }

    @Test func voicesAreOrderedByQualityThenRegionThenNaturalSound() {
        let ordered = [
            MadeUpVoice("com.apple.voice.premium.en-GB.A", "en-GB", .premium),
            MadeUpVoice("com.apple.voice.enhanced.en-US.B", "en-US", .enhanced),
            MadeUpVoice("com.apple.voice.enhanced.en-GB.A", "en-GB", .enhanced),
            MadeUpVoice("com.apple.voice.compact.en-US.B", "en-US", .default),
            MadeUpVoice("com.apple.voice.compact.en-US.C", "en-US", .default),
            MadeUpVoice("com.apple.eloquence.en-US.A", "en-US", .default),
            MadeUpVoice("com.apple.voice.compact.en-GB.A", "en-GB", .default),
        ]
        let japanese = MadeUpVoice("com.apple.voice.premium.ja-JP.A", "ja-JP", .premium)
        let ranked = AVSpeechSynthesisVoice.ranked(for: "en", among: [japanese] + ordered.reversed())
        #expect(ranked.map(\.identifier) == ordered.map(\.identifier))
    }

    @Test func noveltyVoicesAreLeftOut() {
        let names = Set(Speaker.voices(for: "en").map(\.name))
        #expect(names.isDisjoint(with: ["Bells", "Zarvox", "Bubbles", "Whisper"]))
        #expect(names.contains("Samantha"))
    }
}
