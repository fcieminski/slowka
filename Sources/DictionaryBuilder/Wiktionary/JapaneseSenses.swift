import WordModel

enum JapaneseSenses {
    static func split(_ senses: [String]) -> (reading: String, senses: [String]) {
        let matches = senses.map { PATTERNS.JAPANESE_READING.match(in: $0) }
        let readings = matches.compactMap { match in
            match.map { Script.hiragana($0["reading"]!.filter { !WiktionaryImport.SYLLABLE_SEPARATORS.contains($0) }) }
        }
        .unique(by: \.self)
        guard readings.count == 1 else { return ("", senses) }
        return (readings[0], zip(matches, senses).map { match, sense in match?["sense"] ?? sense })
    }
}
