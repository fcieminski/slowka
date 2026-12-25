extension LineBreaks {
    enum LIMITS {
        static let NEARBY_LINES = 40
        static let BLOCK_LINES_ON_EACH_SIDE = 5
        static let MIN_TABLE_ROWS = 3
        static let MAX_FULL_LINES_IN_CHAT = 3
        static let MIN_FILLED_PART_OF_FULL_LINE = 0.97
        static let JAPANESE_SLACK_IN_LETTER_WIDTHS = 4.0
    }
}

extension LetterSpacing {
    enum WIDTHS {
        static let FULL_WIDTH_CHARACTER = 2.0
        static let BROAD_LETTER = 1.5
        static let CAPITAL_LETTER = 1.3
        static let LETTER = 1.0
        static let THIN_LETTER = 0.5
    }
    static let FIRST_FULL_WIDTH_SCALAR: UInt32 = 0x3000
    static let THIN_LETTERS: Set<Character> = [
        "i", "j", "l", "t", "f", "r", "I", ".", ",", ":", ";", "'", "’", "!", "|", "(", ")", "-", " ",
    ]
    static let BROAD_LETTERS: Set<Character> = ["m", "w", "M", "W", "—"]
}

extension Line {
    static let MIN_WIDE_LINE_WIDTH = 30
    static let LETTER_LABEL_OFFSET = 100
    static let UNFINISHED_ENDINGS = MARKS.COMMAS.union(MARKS.HYPHENS).union([";", "–"])
    static let TIME_ENDING = ".m."

    enum WORDS {
        static let LINKING: Set<String> = [
            "a", "an", "the", "and", "or", "but", "my", "their", "our", "your",
            "i", "oraz", "że",
            "der", "das", "den", "dem", "des", "ein", "eine", "einen", "einem", "einer", "und", "oder",
        ]
        static let NOT_LINKING_CAPITALS: Set<String> = ["I", "A"]
        static let PREPOSITIONS: Set<String> = [
            "of", "to", "in", "on", "at", "by", "for", "from", "with",
            "w", "z", "na", "do", "od", "po", "za", "o", "u", "ze", "we", "dla", "przez", "przy", "nad", "pod",
            "im", "am", "zu", "zum", "zur", "von", "vom", "mit", "auf", "für", "aus", "bei", "nach",
        ]
    }

    enum PATTERNS {
        nonisolated(unsafe) static let SENTENCE_END_INSIDE = /([\p{L}.]*\p{Ll})[.!?…]["”’)]*\s+\p{Lu}/
        nonisolated(unsafe) static let ITEM_START = /[（(]?\d{1,2}\s*[)）．]|[①-⑳]|[（(]?[a-z]\)|[\p{Lu}\p{Lo}][^\s:：。、]{0,9}\s?[:：]/
        nonisolated(unsafe) static let LABEL = /(\d{1,2}|[a-z])\.\s/
        nonisolated(unsafe) static let BULLET = /[•●■▪‣・*–-]|[（(]?(\d{1,2}|[a-z])[)）．.]/
        nonisolated(unsafe) static let COLUMN_GAP = /\t| {4,}/
        nonisolated(unsafe) static let CELL_BORDER = /\s[-–—=→|\/]\s|:\s|　/
    }
}

extension JapaneseLineBreak {
    static let LINKING_PARTICLES: Set<String> = ["を", "が", "と", "の", "も", "や"]
    static let ENDINGS_OF_TITLES: Set<String> = ["は", "に", "で", "へ", "て", "から", "まで", "より"]
    static let NEVER_FIRST_IN_LINE = PARTICLES.SEPARATE
        .union(PARTICLES.ATTACHED)
        .union(PARTICLES.FOLLOWING)
        .union(PARTICLES.VERB_ENDINGS)
        .union(["や", "た", "し", "ない"])
}
