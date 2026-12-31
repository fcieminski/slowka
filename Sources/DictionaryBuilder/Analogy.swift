struct Analogy {
    private var ruleCounts: [Ending: [Rule: Int]] = [:]
    private var modelCounts: [Ending: Int] = [:]

    init(models: [Model]) {
        for model in models {
            let rules = Set(model.forms.map { Self.rule(from: model.headword, to: $0) })
            for ending in Self.endings(of: model.headword, inflection: model.inflection) {
                for rule in rules { ruleCounts[ending, default: [:]][rule, default: 0] += 1 }
                modelCounts[ending, default: 0] += 1
            }
        }
    }

    func forms(of headword: String, inflection: String = "") -> [String] {
        let endings = Self.endings(of: headword, inflection: inflection)
        guard let ending = endings.first(where: { modelCounts[$0, default: 0] >= LIMITS.MIN_MODELS }) else { return [] }
        let required = LIMITS.MIN_SHARE_OF_MODELS * Double(modelCounts[ending]!)
        return ruleCounts[ending, default: [:]]
            .filter { Double($0.value) >= required && $0.key.removedCount < headword.count }
            .map { String(headword.dropLast($0.key.removedCount) + $0.key.added) }
    }

    private static func endings(of headword: String, inflection: String) -> [Ending] {
        let longest = min(LIMITS.MAX_ENDING_LENGTH, headword.count)
        return stride(from: longest, to: 0, by: -1).map { Ending(inflection: inflection, text: headword.suffix($0)) }
    }

    private static func rule(from headword: String, to form: String) -> Rule {
        let shared = zip(headword, form).prefix { $0 == $1 }.count
        return Rule(removedCount: headword.count - shared, added: form.dropFirst(shared))
    }
}
