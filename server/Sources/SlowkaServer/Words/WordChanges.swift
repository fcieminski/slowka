import Hummingbird
import WordModel

extension WordChanges {
    func newWord() throws -> Word {
        try applied(to: Word(language: "", headword: ""))
    }

    func applied(to word: Word) throws -> Word {
        var changed = word
        changed.language = language ?? word.language
        changed.headword = headword ?? word.headword
        changed.reading = reading ?? word.reading
        let newSurface = surface ?? word.surface
        changed.surface = newSurface.isEmpty ? changed.headword : newSurface
        changed.partOfSpeech = partOfSpeech ?? word.partOfSpeech
        changed.meaning = meaning ?? word.meaning
        changed.meaningSource = meaningSource ?? word.meaningSource
        changed.sentence = sentence ?? word.sentence
        changed.spokenForm = spokenForm ?? word.spokenForm
        changed = changed.cleaned
        try Self.check(changed, was: word)
        return changed
    }

    private static func check(_ word: Word, was old: Word) throws {
        let isShortEnough = WORD_LIMITS.FIELDS.allSatisfy { field, limit in
            word[keyPath: field] == old[keyPath: field] || !word[keyPath: field].isLonger(than: limit)
        }
        let requirements = [
            (word.headword.contains { !$0.isWhitespace }, MESSAGES.EMPTY_WORD),
            (Languages.ALL.contains(word.language), MESSAGES.UNKNOWN_LANGUAGE),
            (isShortEnough, MESSAGES.TOO_LONG),
        ]
        for (isMet, message) in requirements where !isMet { throw HTTPError(.unprocessableContent, message: message) }
    }
}
