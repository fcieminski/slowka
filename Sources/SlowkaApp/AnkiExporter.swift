import AnkiExport
import Capture
import Foundation
import Language
import Speech
import WordModel

public struct AnkiExporter {
    let builder: WordBuilder
    let speaker: Speaker
    let options: AnkiOptions
    let voices: [String: String]

    public init(builder: WordBuilder, speaker: Speaker, options: AnkiOptions, voices: [String: String] = [:]) {
        self.builder = builder
        self.speaker = speaker
        self.options = options
        self.voices = voices
    }

    public func export(_ words: [Word], to file: URL, progress: (Int) -> Void = { _ in }) async throws -> Outcome {
        var notes: [AnkiNote] = []
        var withoutVoice: [Word] = []
        var unreadable: [Word] = []
        for word in words {
            try Task.checkCancellation()
            var audio: URL?
            do {
                if options.audio { audio = try await recording(of: word) }
            } catch SpeechError.noVoice {
                withoutVoice.append(word)
            } catch SpeechError.silent {
                unreadable.append(word)
            }
            notes.append(note(for: word, audio: audio))
            progress(notes.count)
            await Task.yield()
        }
        try AnkiPackage.write(notes, options: options, to: file)
        return Outcome(count: notes.count, withoutVoice: withoutVoice, unreadable: unreadable)
    }

    private func recording(of word: Word) async throws -> URL {
        try await speaker.record(word.spokenText, language: word.language, voice: voices[word.language])
    }

    private func note(for word: Word, audio: URL?) -> AnkiNote {
        AnkiNote(
            word: word,
            languageName: Languages.title(word.language),
            ruby: JapaneseReading.ruby(headword: word.headword, reading: word.reading),
            sentence: builder.sentencePieces(of: word),
            audio: audio)
    }
}
