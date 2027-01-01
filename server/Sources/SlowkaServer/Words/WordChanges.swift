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
        return try changed.cleaned.checked(was: word)
    }
}
