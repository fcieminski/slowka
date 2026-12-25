import WordModel

public struct JapaneseInflection: Sendable {
    private let headwords: @Sendable (String) -> [JapaneseHeadword]

    public init(headwords: @escaping @Sendable (String) -> [JapaneseHeadword]) {
        self.headwords = headwords
    }

    public func baseForms(of form: String) -> [BaseForm] {
        guard form.count <= LIMITS.MAX_FORM_LENGTH else { return [] }
        var candidates: [Candidate] = []
        var seen: Set<Piece> = []
        var pieces = [Piece(text: form, shape: Script.hasKanji(form) ? [.UNTOUCHED, .NEGATIVE_STEM] : .UNTOUCHED)]
        for step in 1...LIMITS.MAX_STEPS where !pieces.isEmpty {
            pieces = pieces.flatMap(shortened).filter { seen.insert($0).inserted }
            for piece in pieces where piece.text != form && !candidates.contains(where: { $0.base.text == piece.text }) {
                let shape = pieces.filter { $0.text == piece.text }.reduce(WordShape()) { $0.union($1.shape) }
                let matching = headwords(piece.text).filter { Self.inflects($0, like: shape) }
                if !matching.isEmpty { candidates.append(Candidate(base: BaseForm(piece.text, matching), steps: step)) }
            }
        }
        return candidates.isEmpty ? withoutPolitePrefix(form) : candidates.sorted { $0.order < $1.order }.map(\.base)
    }

    private func withoutPolitePrefix(_ form: String) -> [BaseForm] {
        guard let first = form.first, Self.POLITE_PREFIXES.contains(first), form.count > 1, headwords(form).isEmpty else {
            return []
        }
        let rest = String(form.dropFirst())
        let known = headwords(rest)
        return (known.isEmpty ? [] : [BaseForm(rest, known)]) + baseForms(of: rest)
    }

    private func shortened(_ piece: Piece) -> [Piece] {
        InflectionRules.rules(for: piece.text).compactMap { rule in
            guard !rule.appliesTo.isDisjoint(with: piece.shape), piece.text.hasSuffix(rule.ending) else { return nil }
            let text = piece.text.dropLast(rule.ending.count) + rule.replacement
            return text.isEmpty ? nil : Piece(text: String(text), shape: rule.result)
        }
    }

    private static func inflects(_ headword: JapaneseHeadword, like shape: WordShape) -> Bool {
        headword.partsOfSpeech.contains { name in
            let known = INFLECTION.SHAPES_BY_PART_OF_SPEECH.first { name.hasPrefix($0.name) }
            return known.map { !$0.shape.isDisjoint(with: shape) } ?? false
        }
    }
}
