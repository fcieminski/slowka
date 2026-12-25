import CoreGraphics

struct LineMerger {
    private let japanese: TextLine
    private let visibleIndices: [Int]
    private let visibleCharacters: [Character]
    private let words: [TextLine]
    private let wordStarts: [Int]
    private let letters: [Character]
    private let matches: [Int?]

    static func merged(latin: TextLine, japanese: TextLine) -> TextLine {
        let japanese = withoutLookalikes(japanese)
        return japanese.characters.contains(where: \.isUnspaced) ? LineMerger(latin: latin, japanese: japanese).merged() : latin
    }

    private init(latin: TextLine, japanese: TextLine) {
        self.japanese = japanese
        visibleIndices = japanese.characters.indices.filter { !japanese.characters[$0].isWhitespace }
        visibleCharacters = visibleIndices.map { japanese.characters[$0] }
        words = latin.characters.indices.split { latin.characters[$0].isWhitespace }.map(latin.part)
        wordStarts = words.reduce(into: [0]) { $0.append($0.last! + $1.characters.count) }
        letters = words.flatMap(\.characters)
        matches = Self.matches(of: letters.map(Self.simplified), in: visibleCharacters.map(Self.simplified))
    }

    private func merged() -> TextLine {
        var result: [TextLine] = []
        var unmatchedWords: [Int] = []
        var start = 0
        for word in words.indices {
            guard let place = place(ofWord: word), place.lowerBound >= start else {
                unmatchedWords.append(word)
                continue
            }
            result += replacement(for: unmatchedWords, in: start..<place.lowerBound)
            result.append(words[word])
            unmatchedWords = []
            start = place.upperBound
        }
        result += replacement(for: unmatchedWords, in: start..<visibleIndices.count)
        return result.joinedWithSpaces()
    }

    private func letterRange(ofWord word: Int) -> Range<Int> { wordStarts[word]..<wordStarts[word + 1] }

    private func place(ofWord word: Int) -> Range<Int>? {
        let characters = words[word].characters
        let matches = Array(matches[letterRange(ofWord: word)])
        let matchedLetters = characters.indices.count { characters[$0].isLetter && matches[$0] != nil }
        guard 2 * matchedLetters > characters.count(where: { $0.isLetter || $0.isNumber }),
            let first = matches.firstIndex(where: { $0 != nil }), let last = matches.lastIndex(where: { $0 != nil })
        else { return nil }
        let start = matches[first]!
        let end = matches[last]! + 1
        let before = visibleCharacters[..<start].suffix(first).reversed().prefix(while: \.isLatinLetter).count
        let after = visibleCharacters[end...].prefix(matches.count - 1 - last).prefix(while: \.isLatinLetter).count
        let place = (start - before)..<(end + after)
        return visibleCharacters[place].contains(where: \.isUnspaced) ? nil : place
    }

    private func replacement(for unmatchedWords: [Int], in place: Range<Int>) -> [TextLine] {
        let found = visibleCharacters[place]
        let japaneseCount = found.count(where: \.isUnspaced)
        let isJapaneseWord = japaneseCount > 1 || japaneseCount == 1 && !found.contains(where: \.isLatinLetter)
        guard !unmatchedWords.isEmpty, isJapaneseWord else { return unmatchedWords.map { words[$0] } }
        var line = japanese
        for letter in unmatchedWords.flatMap(letterRange) where !letters[letter].isLetter {
            guard let match = matches[letter], !line.characters[visibleIndices[match]].isUnspaced else { continue }
            line.characters[visibleIndices[match]] = letters[letter]
        }
        return [line.part(visibleIndices[place.lowerBound]...visibleIndices[place.upperBound - 1])]
    }

    private static func matches(of characters: [String], in others: [String]) -> [Int?] {
        var costs = (0...characters.count).map { row in (0...others.count).map { row == 0 ? $0 : row } }
        for i in characters.indices {
            for j in others.indices {
                let replacing = costs[i][j] + (characters[i] == others[j] ? 0 : 1)
                costs[i + 1][j + 1] = min(replacing, costs[i][j + 1] + 1, costs[i + 1][j] + 1)
            }
        }
        var matches = [Int?](repeating: nil, count: characters.count)
        var i = characters.count
        var j = others.count
        while i > 0, j > 0 {
            let isSame = characters[i - 1] == others[j - 1]
            if costs[i][j] == costs[i - 1][j - 1] + (isSame ? 0 : 1) {
                i -= 1
                j -= 1
                if isSame { matches[i] = j }
            } else if costs[i][j] == costs[i - 1][j] + 1 {
                i -= 1
            } else {
                j -= 1
            }
        }
        return matches
    }

    private static func simplified(_ character: Character) -> String {
        String(SAME_WHEN_COMPARED[character] ?? character)
            .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    private static func withoutLookalikes(_ line: TextLine) -> TextLine {
        var line = line
        for run in line.characters.indices.split(whereSeparator: { !line.characters[$0].isUnspaced }) {
            let last = run.last!
            let character = line.characters[last]
            if run.count == 1 {
                line.characters[last] = MARKS_BY_JAPANESE_LOOKALIKE[character] ?? character
            } else if character == MIDDLE_DOT {
                line.characters[last] = "."
            }
        }
        return line
    }
}
