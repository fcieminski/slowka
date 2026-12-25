import AnkiExport
import Foundation
import Speech
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionary.IS_BUILT, "\(TestDictionary.HOW_TO_BUILD)"))
struct ExportTests {
    private let folder = TemporaryFolder()

    private func export(_ words: [Word], voices: [String: String] = [:]) async throws -> AnkiExporter.Outcome {
        let model = try AppModel.forTests(in: folder)
        let exporter = AnkiExporter(builder: model.builder, speaker: model.speaker, options: AnkiOptions(), voices: voices)
        return try await exporter.export(words, to: folder.url.appending(path: "cards.apkg"))
    }

    @Test func chosenReadingAndVoiceAreRecorded() async throws {
        let written = Word(language: "ja", headword: "辛い", reading: "からい")
        let read = Word(language: "ja", headword: "辛い", reading: "つらい", spokenForm: .reading)
        let otherVoice = try #require(Speaker.voices(for: "ja").last).id
        for (word, voices) in [(written, [:]), (read, [:]), (read, ["ja": otherVoice])] {
            _ = try await export([word], voices: voices)
        }
        let recordings = folder.url.appending(path: APP_DEFAULTS.RECORDINGS_FOLDER)
        #expect(try FileManager.default.contentsOfDirectory(atPath: recordings.path).count == 3)
    }

    @Test func missingVoiceIsNotConfusedWithUnreadableWord() async throws {
        let outcome = try await export([
            Word(language: "la", headword: "domus"),
            Word(language: "en", headword: "家"),
            Word(language: "en", headword: "house"),
        ])
        #expect(outcome.count == 3)
        #expect(outcome.withoutVoice.map(\.headword) == ["domus"])
        #expect(outcome.unreadable.map(\.headword) == ["家"])
    }
}
