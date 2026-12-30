import CoreGraphics
import Foundation

public enum ImageReadError: LocalizedError {
    case nothingFound

    public var errorDescription: String? { "Nie udało się odczytać tekstu z tego obrazu." }
}

extension FuriganaRemover {
    struct MeasuredLine {
        var box: CGRect
        var characterSize: CGFloat
        var isJapanese: Bool
        var isMostlyKana: Bool
    }

    struct FuriganaWord {
        var pixels: [Int]
        var backgroundShade: UInt8
        var edge: Int
    }
}

extension ImagePage {
    struct NearCharacter {
        var index: String.Index
        var distance: CGFloat
        var centerDistance: CGFloat
    }

    struct Reading {
        var text = ""
        var frame = CGRect.null
    }
}

extension ImageReader {
    struct CleanedImage {
        var map: GrayMap
        var lines: [TextLine]
        var furiganaLines: [TextLine] = []
        var scale: CGFloat = 1
    }
}

extension InkStrip {
    struct Blob {
        var box: CGRect
        var pixels: [Int]
    }
}

extension CharacterFrames {
    struct SignsOfShift {
        var minFirstWidthInTypicalWidths: CGFloat
        var minShareOfOverlapping: CGFloat
    }
}

extension SentenceSheet {
    struct Sentence {
        var before: [Character]
        var after: [Character]
    }
}

extension PageLayout {
    struct Glyph {
        var character: Character
        var frame: CGRect?
        var lineNumber: Int?
    }
}
