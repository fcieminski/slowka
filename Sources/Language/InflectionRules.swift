enum InflectionRules {
    private static let ALL: [InflectionRule] =
        INFLECTION.POLITE_ENDINGS.map { InflectionRule($0, "", .WHOLE, .STEM) }
        + [InflectionRule("って", "く", [.WHOLE, .TE], .IKU)]
        + INFLECTION.IRREGULAR_RULES
        + INFLECTION.PAST_RULES
        + INFLECTION.HELPERS_AFTER_TE.flatMap(rulesAfterTe)
        + INFLECTION.ENDINGS_AFTER_STEM.map { InflectionRule($0.ending, "", $0.shape, .STEM) }
        + INFLECTION.NEGATIVE_ENDINGS.map { InflectionRule($0.ending, "", $0.shape, .NEGATIVE_STEM) }
        + INFLECTION.ENDINGS_AFTER_CONDITION.map { InflectionRule("ば" + $0.ending, "ば", $0.shape, .WHOLE) }
        + INFLECTION.ADJECTIVE_ENDINGS.map { InflectionRule("よ" + $0.ending, "いい", $0.shape, .ADJECTIVE) }
        + INFLECTION.ADJECTIVE_ENDINGS.map { InflectionRule($0.ending, "い", $0.shape, .ADJECTIVE) }
        + INFLECTION.GODAN_ROWS.flatMap(godanRules)
        + INFLECTION.ICHIDAN_RULES
        + INFLECTION.NA_ADJECTIVE_ENDINGS.map { InflectionRule($0.ending, "", $0.shape, .NA_ADJECTIVE) }

    private static let BY_LAST_CHARACTER: [Character?: [InflectionRule]] = Dictionary(grouping: ALL) { $0.ending.last }

    static func rules(for form: String) -> [InflectionRule] {
        BY_LAST_CHARACTER[form.last, default: []] + BY_LAST_CHARACTER[nil, default: []]
    }

    private static func godanRules(_ row: GodanRow) -> [InflectionRule] {
        [
            InflectionRule(row.te, row.u, [.WHOLE, .TE], .GODAN),
            InflectionRule(row.i, row.u, [.WHOLE, .STEM], .GODAN),
            InflectionRule(row.a, row.u, .NEGATIVE_STEM, .GODAN),
            InflectionRule(row.a + "れる", row.u, .ICHIDAN, .GODAN),
            InflectionRule(row.a + "せる", row.u, .ICHIDAN, .GODAN),
            InflectionRule(row.a + "される", row.u, .ICHIDAN, .GODAN),
            InflectionRule(row.e + "ば", row.u, .WHOLE, .GODAN),
            InflectionRule(row.o + "う", row.u, .WHOLE, .GODAN),
            InflectionRule(row.e + "る", row.u, .ICHIDAN, .GODAN),
        ]
    }

    private static func rulesAfterTe(_ te: String, _ helper: String, _ shape: WordShape) -> [InflectionRule] {
        let voiced = INFLECTION.VOICED_BY_VOICELESS[te]!
        return [InflectionRule(te + helper, "て", shape, .TE)]
            + ["ん", "い"].map { InflectionRule($0 + voiced + helper, $0 + "で", shape, .TE) }
    }
}
