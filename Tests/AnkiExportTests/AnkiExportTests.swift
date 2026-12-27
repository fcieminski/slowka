import CryptoKit
import Foundation
import Testing
import TestSupport
import WordModel
@testable import AnkiExport

private let WHEN = Date(timeIntervalSince1970: 1_800_000_000)

private func note(
    _ headword: String, language: String = "en", surface: String = "", ruby: [(String, String)] = [],
    meaning: String = "znaczenie", source: MeaningSource = .dictionary, sentence: String = "", id: UUID = UUID(),
    createdAt: Date = WHEN, modifiedAt: Date = WHEN, audio: URL? = nil
) -> AnkiNote {
    let word = Word(
        id: id, language: language, headword: headword, surface: surface, meaning: meaning, meaningSource: source,
        sentence: sentence, createdAt: createdAt, modifiedAt: modifiedAt)
    let ruby = ruby.map { RubySegment(base: $0.0, ruby: $0.1) }
    let pieces = sentence.isEmpty ? [] : pieces(of: sentence, around: word.surface)
    return AnkiNote(word: word, languageName: "Język \(language)", ruby: ruby, sentence: pieces, audio: audio)
}

private func pieces(of sentence: String, around word: String) -> [SentencePiece] {
    let others = sentence.split(separator: word, omittingEmptySubsequences: false).map { piece(String($0)) }
    return Array(others.map { [$0] }.joined(separator: [piece(word, isWord: true)]))
}

private func piece(_ text: String, ruby: String = "", isWord: Bool = false) -> SentencePiece {
    SentencePiece(segments: [RubySegment(base: text, ruby: ruby)], isWord: isWord)
}

private func fields(_ note: AnkiNote, _ change: (inout AnkiOptions) -> Void = { _ in }) -> [AnkiField: String] {
    var options = AnkiOptions()
    change(&options)
    return NoteContent(note: note, options: options).fields
}

struct FieldTests {
    @Test func spaceIsOnlyBeforeKanjiAfterKana() {
        let tea = note("お茶を飲む", ruby: [("お", ""), ("茶", "ちゃ"), ("を", ""), ("飲", "の"), ("む", "")])
        #expect(fields(tea)[.furigana] == "お 茶[ちゃ]を 飲[の]む")
        #expect(fields(note("図書館", ruby: [("図", "と"), ("書", "しょ"), ("館", "かん")]))[.furigana] == "図[と]書[しょ]館[かん]")
        #expect(fields(note("コーヒー", ruby: [("コーヒー", "")]))[.furigana] == "")
    }

    @Test func furiganaIsAboveKanjiInSentence() {
        let word = Word(language: "ja", headword: "本", sentence: "図書館で本を")
        let sentence = [piece("図書館", ruby: "としょかん"), piece("で"), piece("本", ruby: "ほん", isWord: true), piece("を")]
        let book = AnkiNote(word: word, languageName: "Japoński", ruby: [], sentence: sentence, audio: nil)
        let library = "<ruby>図書館<rt>としょかん</rt></ruby>で"
        #expect(fields(book)[.sentence] == "\(library)<b><ruby>本<rt>ほん</rt></ruby></b>を")
        #expect(fields(book)[.sentenceWithGap] == "\(library)<b>[…]</b>を")
        #expect(fields(book) { $0.furigana = false }[.sentence] == "図書館で<b>本</b>を")
    }

    @Test func readingThatGivesWordAwayIsMarkedInSentence() {
        let sentence = [
            piece("日本", ruby: "にほん", isWord: true), piece("で"), piece("日本語", ruby: "にほんご"), piece("と"), piece("日", ruby: "ひ"),
        ]
        let word = Word(language: "ja", headword: "日本", reading: "にほん")
        let japan = AnkiNote(
            word: word, languageName: "Japoński", ruby: [RubySegment(base: "日本", ruby: "にほん")], sentence: sentence, audio: nil)
        let sentenceField = fields(japan)[.sentence]
        #expect(sentenceField?.contains("<ruby class=\"answer\">日本語<rt>にほんご</rt></ruby>と<ruby>日<rt>ひ</rt></ruby>") == true)
    }

    @Test func gapHidesEveryOccurrenceOfWord() {
        let word = note("give up", surface: "gave up", sentence: "She gave up. He gave up too.")
        #expect(fields(word)[.sentenceWithGap] == "She <b>[…]</b>. He <b>[…]</b> too.")
    }

    @Test func sentenceWithoutWordIsNotOnFrontOfReverseCard() {
        let word = fields(note("go", surface: "went", sentence: "He goes home."))
        #expect(word[.sentence] == "He goes home.")
        #expect(word[.sentenceWithGap] == "")
    }

    @Test func htmlCharactersAreShownLiterally() {
        let word = fields(note("R&D", meaning: "a < b\nc", sentence: "Our R&D is <b>small</b>."))
        #expect(word[.word] == "R&amp;D")
        #expect(word[.meaning] == "<div>a &lt; b</div><div>c</div>")
        #expect(word[.sentence] == "Our <b>R&amp;D</b> is &lt;b&gt;small&lt;/b&gt;.")
    }

    @Test func ankiCommandsAreShownLiterally() {
        let word = fields(note("[sound:a.mp3]", meaning: "[latex]x[/latex]"))
        #expect(word[.word] == "&#91;sound:a.mp3]")
        #expect(word[.meaning] == "<div>&#91;latex]x&#91;/latex]</div>")
    }

    @Test func newLineInSentenceStays() {
        #expect(fields(note("Bye", sentence: "- Hello.\r\n- Bye."))[.sentence] == "- Hello.<br>- <b>Bye</b>.")
    }

    @Test func hyphenFromMicrosoftWordDoesNotShiftFields() {
        let content = NoteContent(note: note("cat", sentence: "Two hyphen\u{1F}ated cats"), options: AnkiOptions())
        #expect(content.joined.split(separator: "\u{1F}", omittingEmptySubsequences: false).count == AnkiField.allCases.count)
    }

    @Test func machineTranslationHasLabel() {
        #expect(fields(note("cat", source: .machineTranslation))[.meaningRemark] == "tłumaczenie maszynowe")
        #expect(fields(note("cat", source: .dictionary))[.meaningRemark] == "")
    }

    @Test func disabledOptionGivesEmptyField() {
        let word = note("茶", language: "ja", ruby: [("茶", "ちゃ")], sentence: "お茶", audio: URL(filePath: "/a/b1.mp3"))
        let off = fields(word) {
            $0.furigana = false
            $0.audio = false
            $0.sentence = false
        }
        for field in [AnkiField.furigana, .audio, .sentence, .sentenceWithGap, .reverseCard] { #expect(off[field] == "") }
        let on = fields(word) { $0.reverseCard = true }
        #expect(on[.audio] == "[sound:b1.mp3]")
        #expect(on[.reverseCard] == "1")
    }

    @Test(arguments: ["", " \n "])
    func wordWithoutMeaningHasNoReverseCard(meaning: String) {
        #expect(fields(note("cat", meaning: meaning)) { $0.reverseCard = true }[.reverseCard] == "")
    }
}

struct NoteTypeTests {
    @Test func changedNoteTypeHasNewDate() throws {
        let json = try JSONSerialization.data(withJSONObject: NoteType.json, options: .sortedKeys)
        let fingerprint = SHA256.hash(data: json).prefix(4).map { String(format: "%02x", $0) }.joined()
        #expect(
            fingerprint == "ed88bad3",
            "After changing the look, raise NoteType.MODIFIED_AT and put the new fingerprint here. Do not change the list of fields or the numbers."
        )
    }
}

struct PackageTests {
    private let folder = TemporaryFolder()

    private func export(_ notes: [AnkiNote], _ change: (inout AnkiOptions) -> Void = { _ in }) throws -> (
        database: Database, files: [String]
    ) {
        var options = AnkiOptions()
        change(&options)
        let package = folder.url.appending(path: "\(UUID().uuidString).apkg")
        let contents = package.appendingPathExtension("unpacked")
        try AnkiPackage.write(notes, options: options, to: package)
        let unzip = try Process.run(URL(filePath: "/usr/bin/unzip"), arguments: ["-q", package.path, "-d", contents.path])
        unzip.waitUntilExit()
        let files = try FileManager.default.contentsOfDirectory(atPath: contents.path).sorted()
        return (try Database(path: contents.appending(path: "collection.anki21").path, readOnly: true), files)
    }

    @Test func cardNumbersAreStableAndDoNotCollide() throws {
        let notes = (0..<300).map {
            note("słowo\($0)", id: UUID(uuidString: String(format: "00000000-0000-4000-8000-%012d", $0))!)
        }
        func ids(_ notes: [AnkiNote]) throws -> [String: Int64] {
            let rows = try export(notes) { $0.reverseCard = true }.database
                .query("SELECT n.guid || c.ord, c.id FROM cards c JOIN notes n ON n.id = c.nid") { ($0.text(0), $0.integer(1)) }
            return Dictionary(uniqueKeysWithValues: rows)
        }
        let first = try ids(notes)
        #expect(first.count == 600)
        #expect(try ids(notes.reversed()) == first)
    }

    @Test func newRecordingRefreshesNote() throws {
        let audio = folder.url.appending(path: "recording1.mp3")
        try Data([1]).write(to: audio)
        try FileManager.default.setAttributes([.modificationDate: WHEN + 90], ofItemAtPath: audio.path)
        let times = try export([note("cat", audio: audio), note("dog")]).database.query("SELECT mod FROM notes ORDER BY mod") {
            $0.integer(0)
        }
        #expect(times == [1_800_000_000, 1_800_000_090])
    }

    @Test func newCardsComeInOrderOfSaving() throws {
        func positions(_ notes: [AnkiNote]) throws -> [String: Int64] {
            let rows = try export(notes).database.query("SELECT n.sfld, c.due FROM cards c JOIN notes n ON n.id = c.nid") {
                ($0.text(0), $0.integer(1))
            }
            return Dictionary(uniqueKeysWithValues: rows)
        }
        let first = note("first")
        let second = note("second", createdAt: WHEN + 10)
        let other = note("猫", language: "ja", createdAt: WHEN + 20)
        let next = note("next day", createdAt: WHEN + 86_400)
        let start = Int64((WHEN.timeIntervalSince1970 - 1_796_083_200) / 600)
        #expect(try positions([other, second, first]) == ["first": start, "second": start + 1, "猫": start])
        #expect(try positions([next, first])["next day"] == start + 144 && positions([next])["next day"] == start + 144)
        #expect(try positions([note("old", createdAt: Date(timeIntervalSince1970: 0))]) == ["old": 1])
    }

    @Test func modificationTimeIsLatestOfWordOptionsAndNoteType() throws {
        let id = UUID()
        func modified(optionsChanged: Date, wordChanged: Date = WHEN) throws -> [Int64] {
            try export([note("cat", id: id, modifiedAt: wordChanged)]) { $0.changedAt = optionsChanged }.database.query(
                "SELECT mod FROM notes WHERE guid = ?", [.text(id.uuidString.lowercased())]
            ) { $0.integer(0) }
        }
        #expect(try modified(optionsChanged: .distantPast) == [1_800_000_000])
        #expect(try modified(optionsChanged: WHEN + 60) == [1_800_000_060])
        #expect(try modified(optionsChanged: .distantPast, wordChanged: .distantPast) == [NoteType.MODIFIED_AT])
    }

    @Test func sharedRecordingIsInPackageOnce() throws {
        let recording = folder.url.appending(path: "recording1.mp3")
        try Data([1, 2, 3]).write(to: recording)
        let notes = [note("list", audio: recording), note("list", audio: recording), note("cat")]
        #expect(try export(notes).files == ["0", "collection.anki21", "media"])
        #expect(try export(notes) { $0.audio = false }.files == ["collection.anki21", "media"])
    }

    @Test func missingRecordingStopsExport() {
        #expect(throws: CocoaError.self) { try export([note("cat", audio: folder.url.appending(path: "missing.mp3"))]) }
    }

    @Test func everyLanguageHasSubdeck() throws {
        let decks = try export([note("cat"), note("猫", language: "ja")]).database.query("SELECT decks FROM col") { $0.text(0) }[0]
        let names = try #require(JSONSerialization.jsonObject(with: Data(decks.utf8)) as? [String: [String: Any]]).values
            .compactMap { $0["name"] as? String }
        #expect(names.sorted() == ["Default", "Słówka::Język en", "Słówka::Język ja"])
    }
}
