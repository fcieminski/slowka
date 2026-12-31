import Foundation
import WordModel

extension MazurekWord {
    init?(_ entry: XMLPart) {
        let senses = entry.parts("sense").map(Mazurek.Sense.init).filter { !$0.gloss.isEmpty }
        guard let first = senses.first else { return nil }
        let attributes = Dictionary(
            entry.allParts("attributeList").map { ($0.attributes["type"], $0.attributes["value"]) }, uniquingKeysWith: { $1 })
        writings = entry.parts("k_ele").map(Mazurek.Writing.init)
        readings = entry.parts("r_ele").map(Mazurek.Reading.init)
        self.senses = senses.map(\.gloss)
        label = Self.label(of: first.partsOfSpeech)
        partsOfSpeech = senses.flatMap(\.partsOfSpeech).unique(by: \.self)
        isUsuallyKana = first.notes.contains(Mazurek.USUALLY_KANA)
        isCommon = attributes["COMMON_WORD"] != nil
        priority = attributes["PRIORITY"].flatMap { $0 }.flatMap { Int($0) } ?? Mazurek.UNKNOWN_PRIORITY
        isFromCounters = Set(entry.allParts("groupsList").map(\.text)) == [Mazurek.COUNTERS_GROUP]
    }

    private static func label(of partsOfSpeech: [String]) -> String {
        let labels = partsOfSpeech.compactMap { name in
            Mazurek.LABELS[name] ?? (name.contains(" verb") && !name.contains("transitive") ? PART_OF_SPEECH.VERB : nil)
        }
        return labels.unique(by: \.self).prefix(Mazurek.MAX_LABELS).joined(separator: Mazurek.LABEL_SEPARATOR)
    }
}

extension Mazurek.Writing {
    fileprivate init(_ part: XMLPart) {
        text = part.texts("keb")[0]
        notes = Set(part.texts("ke_inf"))
        marks = Set(part.texts("ke_pri"))
    }
}

extension Mazurek.Reading {
    fileprivate init(_ part: XMLPart) {
        text = part.texts("reb")[0]
        notes = Set(part.texts("re_inf"))
        marks = Set(part.texts("re_pri"))
        onlyFor = part.texts("re_restr")
        isWithoutKanji = !part.parts("re_nokanji").isEmpty
    }
}

extension Mazurek.Sense {
    fileprivate init(_ part: XMLPart) {
        gloss = Self.gloss(of: part)
        partsOfSpeech = part.texts("pos")
        notes = part.texts("misc")
    }

    private static func gloss(of part: XMLPart) -> String {
        let glosses = polishTexts(part, "gloss").map { $0.trimmingCharacters(in: Mazurek.CHARACTERS_AROUND_GLOSS) }
            .filter { !Mazurek.MISSING_GLOSS.matches($0) }
        guard !glosses.isEmpty else { return "" }
        let notes = polishTexts(part, "s_inf").map { Mazurek.LOANWORD_ORIGIN.replaceAll(in: $0) }
        let comments = notes.filter { !$0.isEmpty }.map { " (\($0))" }.joined()
        return Gloss.cleaned((glosses.joined(separator: ", ") + comments).replacing(Mazurek.UNSURE_MARK, with: ""))
    }

    private static func polishTexts(_ part: XMLPart, _ name: String) -> [String] {
        part.parts(name).filter { $0.attributes["xml:lang"] == Mazurek.POLISH_GLOSS }.map(\.text)
    }
}
