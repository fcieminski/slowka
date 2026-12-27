import WordModel

struct NoteContent {
    let fields: [AnkiField: String]

    init(note: AnkiNote, options: AnkiOptions) {
        let word = note.word
        let meaning = Self.meaning(word.meaning)
        let marked =
            options.sentence ? MarkedSentence(pieces: note.sentence, word: note.ruby, hasFurigana: options.furigana) : nil
        let recording = options.audio ? note.audio?.lastPathComponent : nil
        fields = [
            .word: word.headword.html,
            .furigana: options.furigana ? Self.furigana(note.ruby) : "",
            .meaning: meaning,
            .meaningRemark: word.meaningSource == .machineTranslation ? Self.MACHINE_TRANSLATION : "",
            .sentence: marked?.highlighted ?? "",
            .sentenceWithGap: marked?.withGap ?? "",
            .audio: recording.map { "[sound:\($0)]" } ?? "",
            .language: word.language,
            .reverseCard: options.reverseCard && !meaning.isEmpty ? Self.YES : "",
        ]
    }

    var cardCount: Int64 { fields[.reverseCard] == Self.YES ? 2 : 1 }
    var joined: String { AnkiField.allCases.map { fields[$0] ?? "" }.joined(separator: Self.FIELD_SEPARATOR) }

    private static func meaning(_ text: String) -> String {
        text.split(whereSeparator: \.isNewline)
            .filter { !$0.allSatisfy(\.isWhitespace) }
            .map { "<div>\($0.html)</div>" }
            .joined()
    }

    private static func furigana(_ ruby: [RubySegment]) -> String {
        guard ruby.contains(where: { !$0.ruby.isEmpty }) else { return "" }
        var text = ""
        for segment in ruby {
            if segment.ruby.isEmpty {
                text += segment.base.html
            } else {
                let space = text.isEmpty || text.hasSuffix("]") ? "" : " "
                text += "\(space)\(segment.base.html)[\(segment.ruby.html)]"
            }
        }
        return text
    }
}
