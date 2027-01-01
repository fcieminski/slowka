import Capture
import Foundation

extension TextChoice {
    init(_ choice: SentenceChoice) {
        self.init(
            text: choice.text,
            pieces: choice.pieces.map { piece in
                let range = NSRange(piece.range, in: choice.text)
                return TextPiece(text: piece.text, isWord: piece.isWord, start: range.location, length: range.length)
            })
    }
}
