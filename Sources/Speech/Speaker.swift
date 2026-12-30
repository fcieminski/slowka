import AVFoundation
import CryptoKit
import Foundation

@MainActor
public final class Speaker {
    private let cache: URL
    private let player = AVSpeechSynthesizer()
    private let recorder = AVSpeechSynthesizer()
    private let recordingEnd = RecordingEnd()
    private var bestVoices: [String: AVSpeechSynthesisVoice] = [:]

    public init(cache: URL) {
        self.cache = cache
        recorder.delegate = recordingEnd
        NotificationCenter.default.addObserver(
            forName: AVSpeechSynthesizer.availableVoicesDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.bestVoices = [:] }
        }
    }

    public nonisolated static func voices(for language: String) -> [Voice] {
        AVSpeechSynthesisVoice.ranked(for: language).map {
            Voice(id: $0.identifier, name: $0.name, quality: $0.quality)
        }
    }

    public func speak(_ text: String, language: String, voice: String? = nil) throws {
        let utterance = utterance(text, try systemVoice(language: language, id: voice))
        player.stopSpeaking(at: .immediate)
        player.speak(utterance)
    }

    public func record(_ text: String, language: String, voice: String? = nil) async throws -> URL {
        let systemVoice = try systemVoice(language: language, id: voice)
        let file = cache.appending(path: Self.fileName(text: text, voice: systemVoice.identifier))
        if FileManager.default.fileExists(atPath: file.path) { return file }

        let utterance = utterance(text, systemVoice)
        guard !utterance.speechString.isEmpty else { throw SpeechError.silent(text: text) }
        let sound = await sound(of: utterance)
        try Task.checkCancellation()
        guard let mp3 = await Self.mp3(from: sound) else { throw SpeechError.silent(text: text) }
        try FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
        try mp3.write(to: file, options: .atomic)
        return file
    }

    private func sound(of utterance: AVSpeechUtterance) async -> Sound {
        let parts = AsyncStream<Sound> { stream in
            if #available(macOS 27, *) { recordingEnd.of(utterance) { stream.finish() } }
            recorder.write(utterance) { @Sendable buffer in
                guard let buffer = buffer as? AVAudioPCMBuffer, buffer.frameLength > 0, let channel = buffer.floatChannelData?[0]
                else { return stream.finish() }
                let samples = Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
                stream.yield(Sound(samples: samples, sampleRate: buffer.format.sampleRate))
            }
        }
        var sound = Sound(samples: [], sampleRate: 0)
        for await part in parts {
            sound.samples += part.samples
            sound.sampleRate = part.sampleRate
        }
        return sound
    }

    @concurrent private nonisolated static func mp3(from sound: Sound) async -> Data? { sound.leveled()?.mp3() }

    private nonisolated static func fileName(text: String, voice: String) -> String {
        let digest = SHA256.hash(data: Data("\(RECORDING.VERSION)|\(voice)|\(text)".utf8))
        let code = digest.map { String(format: "%02x", $0) }.joined().prefix(RECORDING.FILE_CODE_LENGTH)
        return "\(RECORDING.FILE_PREFIX)\(code).mp3"
    }

    private func systemVoice(language: String, id: String?) throws -> AVSpeechSynthesisVoice {
        if let chosen = id.flatMap(AVSpeechSynthesisVoice.init(identifier:)) ?? bestVoices[language] { return chosen }
        guard let best = AVSpeechSynthesisVoice.ranked(for: language).first else { throw SpeechError.noVoice(language: language) }
        bestVoices[language] = best
        return best
    }

    private func utterance(_ text: String, _ voice: AVSpeechSynthesisVoice) -> AVSpeechUtterance {
        let withoutMarkup = text.replacing(UTTERANCE.MARKUP_START, with: " ")
        let utterance = AVSpeechUtterance(string: withoutMarkup.trimmingCharacters(in: .whitespacesAndNewlines))
        utterance.voice = voice
        utterance.rate = UTTERANCE.RATE
        return utterance
    }
}
