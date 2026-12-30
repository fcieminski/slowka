import AppKit
import UniformTypeIdentifiers

extension ImageDocument {
    static let FILE_TYPES: [UTType] = [.image, .pdf]
    static let PIXELS_PER_PDF_POINT: CGFloat = 3
}

extension ImageWindowView {
    enum LAYOUT {
        static let MIN_SIZE = CGSize(width: 420, height: 320)
        static let MIN_INITIAL_SIZE = CGSize(width: 480, height: 360)
        static let MAX_SHARE_OF_SCREEN: CGFloat = 0.85
    }
}

extension PageCanvas {
    enum ZOOM {
        static let MIN: CGFloat = 0.05
        static let MAX: CGFloat = 8
    }
}

extension PageCanvasView {
    enum MARKER {
        static let COLOR = NSColor(srgbRed: 0.31, green: 0.45, blue: 0.95, alpha: 1)
        static let SAVED_OPACITY: CGFloat = 0.16
        static let HIGHLIGHT_OPACITY: CGFloat = 0.34
        static let CORNER_IN_CHARACTER_SIZES: CGFloat = 0.12
        static let PADDING_IN_CHARACTER_SIZES: CGFloat = 0.06
    }
}

extension ReadingStatus {
    enum TEXTS {
        static let READING = "Czytam tekst z obrazu…"
        static let SLOW_READING = "Pierwszy obraz po aktualizacji systemu czytam nawet dwie minuty…"
    }

    enum TIMES {
        static let SLOW_READING = Duration.seconds(8)
    }
}
