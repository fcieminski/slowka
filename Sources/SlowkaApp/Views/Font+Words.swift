import SwiftUI
import WordModel

extension Font {
    static func headword(_ language: String, size: CGFloat) -> Font {
        language == LANGUAGE_CODES.JAPANESE
            ? .custom(FONTS.JAPANESE_HEADWORD, size: size)
            : .system(size: size, weight: .semibold, design: .serif)
    }

    static func sentence(_ language: String) -> Font {
        language == LANGUAGE_CODES.JAPANESE
            ? .custom(FONTS.JAPANESE_SENTENCE, size: SENTENCE_FONT_SIZE.JAPANESE)
            : .system(size: SENTENCE_FONT_SIZE.OTHER, design: .serif)
    }

    static func reading(size: CGFloat) -> Font { .custom(FONTS.READING, size: size) }
}
