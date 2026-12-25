enum LetterSpacing: CaseIterable {
    case monospaced
    case proportional

    func width(of character: Character) -> Double {
        if character.unicodeScalars.first!.value >= Self.FIRST_FULL_WIDTH_SCALAR { return WIDTHS.FULL_WIDTH_CHARACTER }
        guard self == .proportional else { return WIDTHS.LETTER }
        if Self.THIN_LETTERS.contains(character) { return WIDTHS.THIN_LETTER }
        if Self.BROAD_LETTERS.contains(character) { return WIDTHS.BROAD_LETTER }
        return character.isUppercase ? WIDTHS.CAPITAL_LETTER : WIDTHS.LETTER
    }

    func width(of text: some Sequence<Character>) -> Double { text.reduce(0) { $0 + width(of: $1) } }
}
