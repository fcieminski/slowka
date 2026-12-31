import Lexicon

final class DictionaryContents {
    let language: String
    private(set) var entries: [Entry] = []
    private(set) var partsOfSpeech: [PartOfSpeech: Int] = [:]
    private(set) var downloadDates: [Source: String] = [:]
    private var forms: [String: [Int: Form]] = [:]

    init(language: String) { self.language = language }

    func add(_ source: Source, downloadedOn date: String) { downloadDates[source] = date }

    func entry(_ id: Int) -> Entry { entries[id - 1] }

    func addEntry(
        _ key: WordKey, reading: String = "", jmdictNames: [String] = [], source: Source, senses: [String],
        priority: Int = LOWEST_PRIORITY
    ) -> Int {
        let partOfSpeech = PartOfSpeech(label: key.label, jmdictNames: jmdictNames)
        let number = partsOfSpeech[partOfSpeech] ?? partsOfSpeech.count + 1
        partsOfSpeech[partOfSpeech] = number
        entries.append(
            Entry(key: key, reading: reading, partOfSpeech: number, source: source, senses: senses, priority: priority))
        return entries.count
    }

    func addForm(
        _ text: String, of entry: Int, order: [Int], isInflected: Bool = false, headword: String? = nil,
        reading: String? = nil
    ) {
        let text = text.folded
        if let known = forms[text]?[entry], !order.lexicographicallyPrecedes(known.order) { return }
        forms[text, default: [:]][entry] = Form(
            order: order, isInflected: isInflected, headword: headword, reading: reading)
    }

    var knownForms: Set<String> { Set(forms.keys) }

    var rankedForms: [RankedForm] {
        forms.sorted { $0.key < $1.key }.flatMap { text, found in
            found.sorted { ($0.value.order, $0.key) < ($1.value.order, $1.key) }.enumerated().map { position, item in
                let rank = language == Self.LANGUAGE_RANKED_BY_POSITION ? position : item.value.order[0]
                return RankedForm(text: text, rank: rank, entry: item.key, form: item.value)
            }
        }
    }
}

private func < (left: ([Int], Int), right: ([Int], Int)) -> Bool {
    left.0 == right.0 ? left.1 < right.1 : left.0.lexicographicallyPrecedes(right.0)
}
