import Foundation

extension Reference {
    init?(gloss: String) {
        guard let match = PATTERNS.REFERENCES.lazy.compactMap({ $0.match(in: gloss) }).first,
            Self.isGrammar(match["description"] ?? "")
        else { return nil }
        targets = PATTERNS.TARGET_SEPARATOR.split(PATTERNS.PARENTHESES_OR_ACCENT.replaceAll(in: match["target"]!))
            .map { $0.trimmingCharacters(in: Self.CHARACTERS_AROUND_TARGET) }
            .filter { !$0.isEmpty }
        guard !targets.isEmpty else { return nil }
        meaning = Gloss.cleaned(match["meaning"] ?? "")
    }

    private static func isGrammar(_ description: String) -> Bool {
        PATTERNS.PARENTHESES.replaceAll(in: description, with: " ").lowercased().split { !$0.isLetter }
            .allSatisfy { GRAMMAR_WORDS.contains(String($0)) }
    }
}
