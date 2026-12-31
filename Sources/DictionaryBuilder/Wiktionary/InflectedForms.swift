import Foundation

enum InflectedForms {
    static func find(in text: String, tags: Set<String>, headword: String) -> [String] {
        let isUseful =
            !tags.isEmpty && tags.isDisjoint(with: TAGS.DESCRIPTIVE)
            && !TAGS.UNLIKELY_FORMS.contains { $0.isSubset(of: tags) }
        guard isUseful else { return [] }
        return PATTERNS.FORM_SEPARATOR.split(text)
            .map { PATTERNS.FORM_NOTE.replaceAll(in: $0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { isRealForm($0, of: headword) }
    }

    private static func isRealForm(_ form: String, of headword: String) -> Bool {
        form.contains(where: \.isLetter) && form != headword && form != REFLEXIVE_PRONOUN
            && wordCount(form) <= wordCount(headword)
    }

    private static func wordCount(_ text: String) -> Int { text.split(whereSeparator: \.isWhitespace).count }
}
