import CoreGraphics

extension CharacterFrames {
    enum LIMITS {
        static let MAX_LAST_WIDTH_IN_TYPICAL_WIDTHS: CGFloat = 0.5
    }
}

extension ColumnSplitter {
    enum LIMITS {
        static let MIN_COLUMN_GAP_IN_LINE_HEIGHTS: CGFloat = 0.7
        static let MIN_ALIGNED_LINES = 2
        static let MIN_ALIGNED_LINES_PER_CROSSING_LINE = 2
    }
}

extension FuriganaAssigner {
    enum LIMITS {
        static let MAX_CENTER_DISTANCE_IN_CHARACTER_SIZES: CGFloat = 1.5
        static let MAX_OVERHANG_IN_CHARACTER_SIZES: CGFloat = 1
    }
}

extension FuriganaRemover {
    enum LIMITS {
        static let MAX_FURIGANA_SIZE_IN_CHARACTER_SIZES: CGFloat = 0.75
        static let MIN_FURIGANA_SIZE_IN_CHARACTER_SIZES: CGFloat = 0.15
        static let SEARCH_HEIGHT_IN_CHARACTER_SIZES: CGFloat = 0.95
        static let MAX_GAP_IN_WORD_IN_CHARACTER_SIZES: CGFloat = 0.25
        static let ERASED_EDGE_IN_CHARACTER_SIZES: CGFloat = 0.05
        static let TRIED_SLOPES_IN_PIXELS_PER_COLUMN = stride(from: CGFloat(-0.05), through: 0.05, by: 0.0025)
    }
}

extension GrayMap {
    enum SHADES {
        static let BLACK: UInt8 = 0
        static let WHITE: UInt8 = 255
        static let COUNT = 256
        static let BITS_PER_PIXEL = 8
    }

    enum LIMITS {
        static let TRANSPARENCY_SAMPLE_SIDE_IN_PIXELS = 64
    }
}

extension ImageReader {
    enum LIMITS {
        static let MAX_PIXELS: CGFloat = 16_000_000
        static let MAX_TEXT_SCALE: CGFloat = 2
        static let MAX_FURIGANA_SCALE: CGFloat = 3
        static let MAX_FURIGANA_REMOVALS = 2
    }
}

extension InkStrip {
    enum LIMITS {
        static let DENSEST_ROWS_HEIGHT_IN_CHARACTER_SIZES: CGFloat = 0.9
        static let MAX_BAND_EDGE_SHIFT_IN_CHARACTER_SIZES: CGFloat = 0.15
        static let BRIGHTNESS_SAMPLE_WIDTH_IN_BOX_HEIGHTS: CGFloat = 2
    }
}

extension LineMerger {
    static let MIDDLE_DOT: Character = "・"
    static let MARKS_BY_JAPANESE_LOOKALIKE: [Character: Character] = [
        "ー": "-", "一": "-", "ロ": "□", "口": "□", MIDDLE_DOT: "•", "メ": "x",
    ]
    static let SAME_WHEN_COMPARED: [Character: Character] = [
        "。": ".", "、": ".", "，": ".", ",": ".", "„": ".", "”": "\"", "“": "\"", "–": "-", "—": "-", "ł": "t",
    ]
}

extension LoneTextReader {
    enum LIMITS {
        static let COPIES = 3
        static let MIN_AGREEING_COPIES = 2
        static let COPY_HEIGHT_IN_PIXELS: CGFloat = 100
        static let MARGIN_IN_TEXT_HEIGHTS: CGFloat = 0.2
        static let MAX_WIDTH_IN_TEXT_HEIGHTS: CGFloat = 200
    }
}

extension MixedLines {
    static let LETTERS_MISSING_IN_JAPANESE_READING: Set<Character> = Set("ąćęłńóśźżĄĆĘŁŃÓŚŹŻj")
}

extension PageLayout {
    enum LIMITS {
        static let MAX_SPACING_IN_TYPICAL_SPACINGS: CGFloat = 1.5
        static let MIN_PARAGRAPH_INDENT_IN_LINE_HEIGHTS: CGFloat = 0.7
        static let MAX_LIST_LINE_WIDTH_IN_BLOCK_WIDTHS: CGFloat = 0.75
        static let MAX_WORD_COLUMN_WIDTH_IN_LINE_HEIGHTS: CGFloat = 7
        static let MIN_LINES_IN_LIST_WITHOUT_PUNCTUATION = 4
        static let MAX_FULL_LINES_IN_LIST = 1
    }

    static let HYPHENS: Set<Character> = ["-", "\u{2010}", "\u{AD}", "¬"]
}

extension PlacedLine {
    enum LIMITS {
        static let MIN_SHARED_WIDTH_IN_LINE_HEIGHTS: CGFloat = 0.5
        static let MAX_INDENT_IN_LINE_HEIGHTS: CGFloat = 1.5
        static let MAX_SIZE_RATIO: CGFloat = 1.5
        static let BLANK_LINE_ENDS_IN_CHARACTER_WIDTHS: CGFloat = 0.5
        static let LINE_END_SLACK_IN_LINE_HEIGHTS: CGFloat = 0.5
        static let JAPANESE_LINE_END_SLACK_IN_LINE_HEIGHTS: CGFloat = 2
        static let LIST_NUMBER_DIGITS = 1...2
    }

    static let SENTENCE_ENDS: Set<Character> = [".", "!", "?", "…", "。", "．", "！", "？", "」", "』", "”", "\"", "»"]
    static let COMMAS: Set<Character> = [",", "、", "，"]
    static let LIST_NUMBER_ENDS: Set<Character> = [".", "．", ")", "）"]
}

extension TextLine {
    enum LIMITS {
        static let CUT_EDGE_TOLERANCE_IN_PIXELS: CGFloat = 2
    }
}

extension TextRecognizer {
    enum LIMITS {
        static let MIN_TEXT_HEIGHT_IN_PIXELS: CGFloat = 1
        static let MAX_SMALL_TEXT_HEIGHT_IN_IMAGE_HEIGHTS: CGFloat = 0.01
        static let PIECE_HEIGHT_IN_TEXT_HEIGHTS: CGFloat = 50
        static let PIECE_OVERLAP_IN_TEXT_HEIGHTS: CGFloat = 6
        static let MAX_SHORT_LINE_WIDTH_IN_LINE_HEIGHTS: CGFloat = 2
    }
}

extension UnreadAreas {
    enum LIMITS {
        static let ERASED_ABOVE_LINE_IN_LINE_HEIGHTS: CGFloat = 0.5
        static let ERASED_BELOW_LINE_IN_LINE_HEIGHTS: CGFloat = 0.2
        static let MIN_HEIGHT_IN_LINE_HEIGHTS: CGFloat = 0.5
        static let MAX_HEIGHT_IN_LINE_HEIGHTS: CGFloat = 8
        static let MIN_WIDTH_IN_LINE_HEIGHTS: CGFloat = 2
        static let MARGIN_IN_LINE_HEIGHTS: CGFloat = 1
        static let MAX_INK_IN_PAGE_WIDTHS: CGFloat = 0.6
    }
}

extension Character {
    enum CODE_POINTS {
        static let JAPANESE_PUNCTUATION: ClosedRange<UInt32> = 0x3000...0x303F
        static let FULL_WIDTH_FORMS: ClosedRange<UInt32> = 0xFF00...0xFFEF
    }
}
