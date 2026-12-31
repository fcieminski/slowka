import Foundation

enum Gloss {
    static func cleaned(_ gloss: String) -> String {
        let text = CLEANINGS.reduce(gloss) { text, cleaning in cleaning.pattern.replaceAll(in: text, with: cleaning.replacement) }
            .trimmingCharacters(in: CHARACTERS_AROUND)
        return text.hasPrefix(LEFTOVER_SLASH) ? String(text.dropFirst(LEFTOVER_SLASH.count)) : text
    }
}
