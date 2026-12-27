import AVFoundation
import WordModel

public enum SpeechError: LocalizedError {
    case noVoice(language: String)
    case silent(text: String)

    public var errorDescription: String? {
        switch self {
        case .noVoice(let language):
            "Na tym Macu nie ma głosu dla języka „\(Languages.name(language))”."
        case .silent(let text):
            "Nie udało się nagrać wymowy „\(text)”."
        }
    }
}

public struct Voice: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let quality: AVSpeechSynthesisVoiceQuality
}

struct Sound: Sendable {
    var samples: [Float]
    var sampleRate: Double
}
