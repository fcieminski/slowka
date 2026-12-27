import WordModel

extension WordBuilder {
    public func sentencePieces(of word: Word) -> [SentencePiece] {
        let sentence = word.sentence
        let furigana = SentenceFurigana(builder: self, word: word)
        var pieces: [SentencePiece] = []
        var end = sentence.startIndex
        for place in places(of: word) {
            pieces.append(SentencePiece(segments: furigana.segments(aroundWordIn: end..<place.lowerBound), isWord: false))
            pieces.append(SentencePiece(segments: furigana.segments(ofWordIn: place), isWord: true))
            end = place.upperBound
        }
        pieces.append(SentencePiece(segments: furigana.segments(aroundWordIn: end..<sentence.endIndex), isWord: false))
        return pieces.filter { !$0.segments.isEmpty }
    }
}
