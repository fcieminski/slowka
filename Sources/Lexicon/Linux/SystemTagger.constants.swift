import WordModel

extension SystemTagger {
    static let ENDINGS =
        EnglishEndings.ALL + [
            EnglishEndings.Ending(text: "cked", replacements: ["c"], partsOfSpeech: [PART_OF_SPEECH.VERB]),
            EnglishEndings.Ending(text: "cking", replacements: ["c"], partsOfSpeech: [PART_OF_SPEECH.VERB]),
            EnglishEndings.Ending(text: "ses", replacements: ["sis"], partsOfSpeech: [PART_OF_SPEECH.NOUN]),
        ]
}
