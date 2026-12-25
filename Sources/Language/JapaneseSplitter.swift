import Foundation
import WordModel

struct JapaneseSplitter {
    let isKnown: @Sendable (String) -> Bool

    func words(in text: String, _ run: Range<String.Index>) -> [Range<String.Index>] {
        let pieces = pieces(of: text, in: run)
        var words: [Range<String.Index>] = []
        var first = 0
        while first < pieces.count {
            let candidates = pieces.indices[first...].prefix(LIMITS.MAX_WORD_LENGTH)
            let last = candidates.last { isWord(text, pieces, first, $0) } ?? first
            words.append(pieces[first].lowerBound..<pieces[last].upperBound)
            first = last + 1
        }
        return withWholeNames(words, text)
    }

    private func isWord(_ text: String, _ pieces: [Range<String.Index>], _ first: Int, _ last: Int) -> Bool {
        let word = String(text[pieces[first].lowerBound..<pieces[last].upperBound])
        guard first < last, word.count <= LIMITS.MAX_WORD_LENGTH else { return false }
        let start = String(text[pieces[first]])
        let end = String(text[pieces[last]])
        let next = last + 1 < pieces.count ? String(text[pieces[last + 1]]) : ""
        if Self.PHRASES.contains(word) { return end != Self.TE_ENDING || !Self.HELPERS_AFTER_TE.contains(next) }
        if isParticle(start) || PARTICLES.VERB_ENDINGS.contains(next) { return false }

        let hasParticleInside = pieces[(first + 1)...last].contains { PARTICLES.SEPARATE.contains(String(text[$0])) }
        if hasParticleInside, start != Self.START_OF_IDIOMS_WITH_PARTICLES { return false }
        if PARTICLES.ATTACHED.contains(end), isKnown(String(word.dropLast(end.count))) { return false }
        return isKnown(word)
    }

    private func isParticle(_ text: String) -> Bool {
        PARTICLES.SEPARATE.contains(text) || PARTICLES.ATTACHED.contains(text) || PARTICLES.FOLLOWING.contains(text)
    }

    private func pieces(of text: String, in run: Range<String.Index>) -> [Range<String.Index>] {
        let string = String(text[run]) as CFString
        let all = CFRange(location: 0, length: CFStringGetLength(string))
        let tokenizer = CFStringTokenizerCreate(
            nil, string, all, kCFStringTokenizerUnitWord, Locale(identifier: LANGUAGE_CODES.JAPANESE) as CFLocale)
        var pieces: [Range<String.Index>] = []
        while !CFStringTokenizerAdvanceToNextToken(tokenizer).isEmpty {
            let token = CFStringTokenizerGetCurrentTokenRange(tokenizer)
            let start = text.utf16.index(run.lowerBound, offsetBy: token.location)
            let end = text.utf16.index(start, offsetBy: token.length)
            let piece = text.characterBoundary(start)..<text.characterBoundary(end)
            guard let first = text[piece].first, first.isLetter || first.isNumber else { continue }
            if let previous = pieces.last, continuesPiece(first, after: text[text.index(before: previous.upperBound)]) {
                pieces[pieces.count - 1] = previous.lowerBound..<piece.upperBound
            } else {
                pieces.append(piece)
            }
        }
        return pieces
    }

    private func continuesPiece(_ first: Character, after last: Character) -> Bool {
        Self.SMALL_TSU.contains(last) || first == Self.LONG_VOWEL_MARK
    }

    private func withWholeNames(_ words: [Range<String.Index>], _ text: String) -> [Range<String.Index>] {
        let isScrap = words.map { text[$0].count <= LIMITS.MAX_NAME_SCRAP_LENGTH && !isKnown(String(text[$0])) }
        return words.indices.reduce(into: []) { result, index in
            let word = words[index]
            if index > 0, isScrap[index - 1] || isScrap[index], words[index - 1].upperBound == word.lowerBound,
                text[words[index - 1].lowerBound..<word.upperBound].allSatisfy(\.isKatakana)
            {
                result[result.count - 1] = result[result.count - 1].lowerBound..<word.upperBound
            } else {
                result.append(word)
            }
        }
    }
}

extension String {
    fileprivate func characterBoundary(_ index: Index) -> Index { Index(index, within: self) ?? self.index(after: index) }
}
