struct WiktionaryWord: Sendable {
    private(set) var senses: [String] = []
    private(set) var isEntry = false
    private(set) var references: [Reference] = []
    private(set) var variantOf: [String] = []
    private(set) var comparisonOf: [String] = []
    private(set) var inflection = ""
    var languageCount = 0
    var forms: [String] = []
    var derivedForms: [String] = []

    init() {}

    init(senses: [String]) {
        self.senses = senses
        isEntry = true
    }

    init(_ item: WiktionaryItem, headword: String) {
        let tags = Set(item.tags ?? [])
        for sense in item.senses ?? [] {
            for gloss in sense.glosses ?? [] { add(gloss: gloss, tags: tags.union(sense.tags ?? [])) }
        }
        for form in item.forms ?? [] {
            let tags = Set(form.tags ?? [])
            add(forms: InflectedForms.find(in: form.form, tags: tags, headword: headword), tags: tags)
        }
        inflection = TAGS.INFLECTION.first(where: tags.contains) ?? ""
    }

    mutating func append(_ other: WiktionaryWord) {
        senses += other.senses
        isEntry = isEntry || other.isEntry
        references += other.references
        variantOf += other.variantOf
        comparisonOf += other.comparisonOf
        forms += other.forms
        derivedForms += other.derivedForms
        if inflection.isEmpty { inflection = other.inflection }
        languageCount += other.languageCount
    }

    private mutating func add(gloss: String, tags: Set<String>) {
        if PATTERNS.ORIGIN.matches(gloss), tags.isDisjoint(with: TAGS.FORMS) {
            let origin = LABELS.OF_ORIGIN.first { tags.contains($0.tag) }?.label
            add(sense: [origin, Gloss.cleaned(gloss)].compactMap(\.self).joined(separator: " "))
            return
        }
        if let reference = Reference(gloss: gloss) {
            add(reference, isVariant: PATTERNS.VARIANT.matches(gloss))
            return
        }
        if let comparison = PATTERNS.COMPARISON.match(in: gloss) { comparisonOf.append(comparison["target"]!) }
        let sense = Gloss.cleaned(gloss)
        if sense.contains(where: { $0.isLetter || $0.isNumber }) { add(sense: sense) }
    }

    private mutating func add(sense: String) {
        senses.append(sense)
        isEntry = true
    }

    private mutating func add(_ reference: Reference, isVariant: Bool) {
        references.append(reference)
        if isVariant { variantOf += reference.targets }
        if !reference.meaning.isEmpty { senses.append(reference.meaning) }
    }

    private mutating func add(forms found: [String], tags: Set<String>) {
        forms += found
        guard tags.contains(TAGS.PARTICIPLE) else { return }
        for stem in found.filter({ $0.hasSuffix("y") || $0.hasSuffix("i") }).map({ $0.dropLast() }) {
            derivedForms += InflectedForms.ADJECTIVE_ENDINGS.map { stem + $0 }
        }
    }
}
