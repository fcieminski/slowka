import AVFoundation
import Synchronization

final class RecordingEnd: NSObject, AVSpeechSynthesizerDelegate {
    private let waiting = Mutex<[ObjectIdentifier: @Sendable () -> Void]>([:])

    func of(_ utterance: AVSpeechUtterance, then finish: @escaping @Sendable () -> Void) {
        waiting.withLock { $0[ObjectIdentifier(utterance)] = finish }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { end(utterance) }
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { end(utterance) }

    private func end(_ utterance: AVSpeechUtterance) {
        waiting.withLock { $0.removeValue(forKey: ObjectIdentifier(utterance)) }?()
    }
}
