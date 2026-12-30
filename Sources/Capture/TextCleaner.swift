import Foundation
import Language

enum TextCleaner {
    static func word(_ text: String) -> String {
        let rest = oneLine(text).drop(while: isEdge)
        guard let last = rest.lastIndex(where: { !isEdge($0) }) else { return "" }
        return String(rest[...last])
    }

    private static func isEdge(_ character: Character) -> Bool {
        character.unicodeScalars.first.map(EDGE_CHARACTERS.contains) ?? false
    }

    static func sentence(_ text: String) -> String { oneLine(text).trimmingCharacters(in: .whitespacesAndNewlines) }

    static func withoutListMark(_ sentence: String) -> String { sentence.replacing(PATTERNS.LIST_MARK, with: "") }

    private static func oneLine(_ text: String) -> String {
        let cleaned = withoutRadicals(withoutInvisibleCharacters(text)).replacing(PATTERNS.FOOTNOTE_MARK, with: "")
        return LineJoiner(spacingOf: cleaned[...]).oneLine(cleaned[...])
            .replacing(SOFT_HYPHEN, with: "")
            .replacing(PATTERNS.SPACES, with: " ")
    }

    private static func withoutInvisibleCharacters(_ text: String) -> String {
        let scalars = text.precomposedStringWithCanonicalMapping.unicodeScalars.filter { !INVISIBLE_SCALARS.contains($0) }
        return String(String.UnicodeScalarView(scalars))
    }

    private static func withoutRadicals(_ text: String) -> String {
        String(
            text.map { character in
                guard let scalar = character.unicodeScalars.first, RADICAL_SCALARS.contains(scalar.value) else {
                    return character
                }
                return KANJI_BY_RADICAL[character] ?? String(character).precomposedStringWithCompatibilityMapping.first
                    ?? character
            })
    }
}
