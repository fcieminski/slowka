extension Script {
    enum SCALARS {
        static let HIRAGANA: [ClosedRange<Unicode.Scalar>] = ["\u{3041}"..."\u{309F}"]
        static let KATAKANA: [ClosedRange<Unicode.Scalar>] = ["\u{30A0}"..."\u{30FF}", "\u{FF66}"..."\u{FF9F}"]
        static let HANGUL: [ClosedRange<Unicode.Scalar>] = ["\u{AC00}"..."\u{D7A3}", "\u{1100}"..."\u{11FF}"]
        static let KANJI: [ClosedRange<Unicode.Scalar>] = [
            "\u{4E00}"..."\u{9FFF}",
            "\u{3400}"..."\u{4DBF}",
            "\u{F900}"..."\u{FAFF}",
            "\u{20000}"..."\u{3FFFF}",
            "々"..."〆",
        ]
        static let KATAKANA_WITH_HIRAGANA: ClosedRange<Unicode.Scalar> = "ァ"..."ヶ"
        static let FROM_HIRAGANA_TO_KATAKANA: UInt32 = 0x60
    }
}
