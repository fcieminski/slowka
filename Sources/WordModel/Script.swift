public enum Script {
    public static func isHiragana(_ scalar: Unicode.Scalar) -> Bool { SCALARS.HIRAGANA.contains { $0.contains(scalar) } }
    public static func isKatakana(_ scalar: Unicode.Scalar) -> Bool { SCALARS.KATAKANA.contains { $0.contains(scalar) } }
    public static func isKana(_ scalar: Unicode.Scalar) -> Bool { isHiragana(scalar) || isKatakana(scalar) }
    public static func isHangul(_ scalar: Unicode.Scalar) -> Bool { SCALARS.HANGUL.contains { $0.contains(scalar) } }
    public static func isKanji(_ scalar: Unicode.Scalar) -> Bool { SCALARS.KANJI.contains { $0.contains(scalar) } }

    public static func hasKana(_ text: String) -> Bool { text.unicodeScalars.contains(where: isKana) }
    public static func hasKanji(_ text: String) -> Bool { text.unicodeScalars.contains(where: isKanji) }
    public static func hasHangul(_ text: String) -> Bool { text.unicodeScalars.contains(where: isHangul) }
    public static func isUnspaced(_ text: String) -> Bool { hasKana(text) || hasKanji(text) }

    public static func hiragana(_ text: String) -> String {
        String(String.UnicodeScalarView(text.unicodeScalars.map(hiragana)))
    }

    private static func hiragana(_ scalar: Unicode.Scalar) -> Unicode.Scalar {
        guard SCALARS.KATAKANA_WITH_HIRAGANA.contains(scalar) else { return scalar }
        return Unicode.Scalar(scalar.value - SCALARS.FROM_HIRAGANA_TO_KATAKANA)!
    }
}
