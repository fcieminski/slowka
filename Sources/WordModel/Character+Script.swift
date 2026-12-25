extension Character {
    public var isHiragana: Bool { unicodeScalars.allSatisfy(Script.isHiragana) }
    public var isKatakana: Bool { unicodeScalars.allSatisfy(Script.isKatakana) }
    public var isKana: Bool { unicodeScalars.allSatisfy(Script.isKana) }
    public var isKanji: Bool { Script.hasKanji(String(self)) }
    public var isUnspaced: Bool { Script.isUnspaced(String(self)) }
}
