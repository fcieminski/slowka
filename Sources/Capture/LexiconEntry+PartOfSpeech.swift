import WordModel

extension LexiconEntry {
    var isVerbOrAdjective: Bool {
        partOfSpeech == PART_OF_SPEECH.VERB || partOfSpeech.contains(PART_OF_SPEECH.I_ADJECTIVE)
    }
}
