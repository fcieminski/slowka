import AVFoundation

extension Speaker {
    enum UTTERANCE {
        static let RATE = AVSpeechUtteranceDefaultSpeechRate * 0.9
        static let MARKUP_START = "<"
    }

    enum RECORDING {
        static let VERSION = 1
        static let FILE_PREFIX = "slowka"
        static let FILE_CODE_LENGTH = 32
    }
}

extension Sound {
    enum DECIBELS {
        static let TARGET = -18.0
        static let PEAK = -1.5
        static let SILENCE = -50.0
        static let SPEECH_RANGE = 35.0
        static let ONSET_RANGE = 50.0
    }

    enum SECONDS {
        static let FRAME = 0.010
        static let LEADING_SILENCE = 0.080
        static let FADE_OUT = 0.020
    }

    enum MP3 {
        static let BITRATE_KBPS: Int32 = 64
        static let QUALITY: Int32 = 2
        static let MAX_BYTES_PER_SAMPLE = 1.25
        static let RESERVED_BYTES_PER_CALL = 7200
    }
}

extension AVSpeechSynthesisVoice {
    static let NATURAL_VOICE_PREFIX = "com.apple.voice."
    static let UNWANTED_TRAITS: Traits = [.isNoveltyVoice, .isPersonalVoice]
}
