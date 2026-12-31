import Foundation
import WordModel

public enum UniMorph {
    static func add(_ file: URL, to wiktionary: WiktionaryImport) async throws {
        let rows = try await LineFile.map(file) { Row(String(decoding: $0, as: UTF8.self)) }
        guard !rows.isEmpty else { throw DictionaryError.damaged }
        var forms = inflectedForms(rows, nouns: wiktionary.headwords(label: PART_OF_SPEECH.NOUN))
        for label in LABELS_COMPLETED_BY_ANALOGY {
            complete(&forms[label, default: [:]], headwords: wiktionary.headwords(label: label))
        }
        for (label, formsOfHeadwords) in forms {
            for (headword, found) in formsOfHeadwords {
                let key = WordKey(headword: headword, label: label)
                for form in found { wiktionary.addImportedForm(form, of: key) }
            }
        }
    }

    private static func inflectedForms(_ rows: [Row], nouns: Set<String>) -> [String: [String: Set<String>]] {
        var singulars: [GenderedWord: String] = [:]
        for row in rows {
            guard let gender = row.gender, gender.isSingular, nouns.contains(row.form) else { continue }
            singulars[GenderedWord(headword: row.headword, gender: gender.name)] = row.form
        }
        return rows.reduce(into: [:]) { forms, row in
            let gendered = row.gender.flatMap { singulars[GenderedWord(headword: row.headword, gender: $0.name)] }
            let headword = gendered ?? row.headword
            if row.form != headword { forms[row.label, default: [:]][headword, default: []].insert(row.form) }
        }
    }

    private static func complete(_ forms: inout [String: Set<String>], headwords: Set<String>) {
        let analogy = Analogy(models: forms.map { Analogy.Model(headword: $0.key, forms: Array($0.value)) })
        for headword in headwords where forms[headword] == nil && !headword.contains(" ") {
            forms[headword] = Set(analogy.forms(of: headword))
        }
    }
}

extension UniMorph.Row {
    init?(_ line: String) {
        let columns = line.split(separator: "\t", omittingEmptySubsequences: false)
        guard columns.count >= UniMorph.COLUMN_COUNT, !columns[1].contains(" ") else { return nil }
        headword = String(columns[0])
        form = String(columns[1])
        let features = columns[2].split(separator: ";").map(String.init)
        label = features.first.flatMap { UniMorph.LABELS[String($0.prefix(while: \.isUppercase))] } ?? ""
        gender = UniMorph.Gender(features)
    }
}

extension UniMorph.Gender {
    fileprivate init?(_ features: [String]) {
        guard features.count == UniMorph.NOUN_WITH_GENDER_FEATURE_COUNT, features[0] == UniMorph.NOUN,
            UniMorph.GENDERS.contains(features[1])
        else { return nil }
        name = features[1]
        isSingular = features[2] == UniMorph.SINGULAR
    }
}
