import Capture
import Foundation
import WordModel

enum CommandError: LocalizedError {
    case usage
    case unknownCommand(String)
    case noSuchWord(String)
    case unreadableImage(String)
    case badPoint(String)
    case notOneWord(String)

    var errorDescription: String? {
        switch self {
        case .usage: TEXTS.HELP
        case .unknownCommand(let name): "Unknown command: \(name)\n\n\(TEXTS.HELP)"
        case .noSuchWord(let word): "No saved word: \(word)"
        case .unreadableImage(let file): "Cannot open the image: \(file)"
        case .badPoint(let point): "Not a point, expected x,y: \(point)"
        case .notOneWord(let text): "Not a single word: \(text)"
        }
    }
}

struct CaptureOutput: Encodable {
    var word: Word?
    var choices: [String]?
    var error: String?

    init(_ capture: () throws -> CaptureResult) {
        do {
            switch try capture() {
            case .word(let word): self.word = word
            case .sentence(let choice): choices = choice.pieces.filter(\.isWord).map(\.text)
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct ImageOutput: Encodable {
    struct Frame: Encodable {
        let character: String
        let x: Double
        let y: Double
        let width: Double
        let height: Double
    }

    let text: String
    let frames: [Frame?]
}
