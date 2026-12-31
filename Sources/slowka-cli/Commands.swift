import AnkiExport
import AppKit
import Capture
import ImageText
import Lexicon
import SlowkaApp
import Speech
import WordModel
import WordStore

@MainActor
struct Commands {
    let arguments: Arguments

    func run() async throws {
        let commands: [String: () async throws -> Void] = [
            "word": showWord,
            "words": showWordsFromInput,
            "image": showImage,
            "add": addWord,
            "list": listWords,
            "correct": correctMeaning,
            "language": changeLanguage,
            "delete": deleteWord,
            "record": recordPronunciation,
            "export": exportToAnki,
        ]
        guard let name = arguments.command else { throw CommandError.usage }
        guard let command = commands[name] else { throw CommandError.unknownCommand(name) }
        try await command()
    }

    private func showWord() throws {
        let selection = try selection()
        let builder = try builder()
        try printJSON(CaptureOutput { try builder.build(selection) })
    }

    private func showWordsFromInput() throws {
        let builder = try builder()
        while let line = readLine() {
            let parts = line.split(separator: "\t", maxSplits: 1, omittingEmptySubsequences: false).map(String.init)
            let selection = Selection(text: parts[0], context: parts.count > 1 ? parts[1] : "")
            try printJSON(CaptureOutput { try builder.build(selection) })
        }
    }

    private func showImage() async throws {
        let file = try arguments.value(1)
        let points = try arguments.points()
        guard let image = NSImage(contentsOfFile: file)?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw CommandError.unreadableImage(file)
        }
        let page = try await ImageReader(languages: languages).read(image)
        guard let points else { return try printJSON(output(of: page)) }
        let builder = try builder()
        for point in points { try printJSON(CaptureOutput { try word(at: point, on: page, builder: builder) }) }
    }

    private func output(of page: ImagePage) -> ImageOutput {
        let frames = zip(page.text, page.frames).map { character, frame in
            frame.map {
                ImageOutput.Frame(character: String(character), x: $0.minX, y: $0.minY, width: $0.width, height: $0.height)
            }
        }
        return ImageOutput(text: page.text, frames: frames)
    }

    private func word(at point: CGPoint, on page: ImagePage, builder: WordBuilder) throws -> CaptureResult {
        guard let index = page.index(at: point), let range = builder.wordRange(in: page.text, at: index) else {
            throw CaptureError.empty
        }
        return .word(builder.word(in: page.text, range: range, origin: "", furigana: page.furigana(for: range)))
    }

    private func addWord() throws {
        let selection = try selection()
        guard case .word(let word) = try builder().build(selection) else { throw CommandError.notOneWord(selection.text) }
        try printJSON(try store().add(word).word)
    }

    private func listWords() throws {
        for word in try store().words() { try printJSON(word) }
    }

    private func correctMeaning() throws {
        let store = try store()
        var word = try savedWord(in: store)
        word.meaning = try arguments.value(2)
        word.meaningSource = .user
        try printJSON(try store.update(word))
    }

    private func changeLanguage() throws {
        let store = try store()
        let changed = try builder().changing(try savedWord(in: store), toLanguage: try arguments.value(2))
        try printJSON(try store.update(changed))
    }

    private func deleteWord() throws {
        let store = try store()
        try store.delete([savedWord(in: store)])
    }

    private func recordPronunciation() async throws {
        print(try await speaker.record(try arguments.value(2), language: try arguments.value(1)).path)
    }

    private func exportToAnki() async throws {
        let file = URL(filePath: try arguments.value(1))
        var options = AnkiOptions()
        options.audio = !arguments.has(OPTIONS.NO_AUDIO)
        options.reverseCard = arguments.has(OPTIONS.REVERSE)
        if arguments.has(OPTIONS.NEW_OPTIONS) { options.changedAt = Date() }
        let exporter = AnkiExporter(builder: try builder(), speaker: speaker, options: options)
        let outcome = try await exporter.export(try store().words(), to: file)
        print("Saved: \(outcome.count), without audio: \(outcome.withoutVoice.count + outcome.unreadable.count)")
    }

    private var folder: URL { URL(filePath: arguments.option(OPTIONS.DATA) ?? DEFAULTS.DATA_FOLDER) }

    private var languages: [String] {
        arguments.option(OPTIONS.LANGUAGES)?.split(separator: ",").map(String.init) ?? Languages.USUAL
    }

    private var speaker: Speaker { Speaker(cache: folder.appending(path: APP_DEFAULTS.RECORDINGS_FOLDER)) }

    private func store() throws -> WordStore { try WordStore(folder: folder) }

    private func builder() throws -> WordBuilder {
        let lexicon = try Lexicon(folder: URL(filePath: arguments.option(OPTIONS.DICTIONARIES) ?? DEFAULTS.DICTIONARIES))
        return WordBuilder(lexicon: lexicon, userLanguages: languages)
    }

    private func selection() throws -> Selection {
        Selection(text: try arguments.value(1), context: arguments.option(OPTIONS.SENTENCE) ?? "")
    }

    private func savedWord(in store: WordStore) throws -> Word {
        let headword = try arguments.value(1)
        guard let word = try store.words().first(where: { $0.headword == headword }) else {
            throw CommandError.noSuchWord(headword)
        }
        return word
    }

    private func printJSON(_ value: some Encodable) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        print(String(decoding: try encoder.encode(value), as: UTF8.self))
    }
}
