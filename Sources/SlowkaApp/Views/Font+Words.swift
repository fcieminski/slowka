import SwiftUI
import WordModel

extension Font {
    static func headword(_ language: String, size: CGFloat) -> Font {
        language == LANGUAGE_CODES.JAPANESE
            ? .custom(FONTS.JAPANESE_HEADWORD, size: size)
            : .system(size: size, weight: .semibold, design: .serif)
    }

    static func reading(size: CGFloat) -> Font { .custom(FONTS.READING, size: size) }
}

extension NSFont {
    static func sentence(_ language: String, isWord: Bool) -> NSFont {
        let japanese = NSFont(
            name: isWord ? FONTS.JAPANESE_HEADWORD : FONTS.JAPANESE_SENTENCE, size: SENTENCE_FONT_SIZE.JAPANESE)
        if language == LANGUAGE_CODES.JAPANESE, let japanese { return japanese }
        let system = NSFont.systemFont(ofSize: SENTENCE_FONT_SIZE.OTHER, weight: isWord ? .bold : .regular)
        return system.fontDescriptor.withDesign(.serif).flatMap { NSFont(descriptor: $0, size: SENTENCE_FONT_SIZE.OTHER) }
            ?? system
    }
}
