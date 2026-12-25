import CoreGraphics
import WordModel

struct MixedLines {
    private let japanese = TextRecognizer(languages: [LANGUAGE_CODES.JAPANESE], detectsLanguage: false, correctsWords: false)
    private let latin = TextRecognizer(languages: [LANGUAGE_CODES.ENGLISH], detectsLanguage: false)

    func repaired(_ lines: [TextLine], in map: GrayMap, scale: CGFloat) async throws -> [TextLine] {
        let hasLatinLine = lines.contains(where: Self.isLatin)
        let japaneseReading = hasLatinLine ? try await japanese.lines(in: map, scale: scale) : []
        let japaneseFrames = lines.filter(Self.isMixed).flatMap { line in
            zip(line.characters, line.frames).filter(\.0.isUnspaced).map(\.1)
        }
        let latinReading = japaneseFrames.isEmpty ? [] : try await latin.lines(in: map.erasing(japaneseFrames), scale: scale)
        return lines.map { line in
            if Self.isMixed(line) {
                return Self.withMissingLetters(line, from: latinReading.filter { Self.isLevel(line, with: $0) })
            }
            let center = line.box.center
            guard Self.isLatin(line), let same = japaneseReading.first(where: { !$0.isVertical && $0.box.contains(center) })
            else { return line }
            return LineMerger.merged(latin: line, japanese: same)
        }
    }

    private static func isLatin(_ line: TextLine) -> Bool {
        !line.isVertical && line.characters.contains(where: \.isLetter) && !line.characters.contains(where: \.isUnspaced)
    }

    private static func isMixed(_ line: TextLine) -> Bool {
        !line.isVertical && line.characters.contains(where: \.isLatinLetter) && line.characters.contains(where: \.isUnspaced)
    }

    private static func isLevel(_ line: TextLine, with other: TextLine) -> Bool {
        let middle = other.box.midY
        return line.box.minY < middle && middle < line.box.maxY
    }

    static func withMissingLetters(_ line: TextLine, from latinReading: [TextLine]) -> TextLine {
        let latinWords = latinReading.flatMap { line in letterRuns(line).map(line.part) }
        var result = line
        for run in letterRuns(line).reversed() {
            let word = line.part(run)
            let box = word.box
            let pieces = latinWords.filter { box.minX < $0.box.midX && $0.box.midX < box.maxX }
            let isNameInPieces = pieces.dropFirst().contains { $0.characters[0].isUppercase }
            guard !isNameInPieces, pieces.reduce(0, { $0 + $1.characters.count }) == run.count else { continue }
            let completed = withMissingLetters(word, fromPieces: pieces)
            result.characters.replaceSubrange(run, with: completed.characters)
            result.frames.replaceSubrange(run, with: completed.frames)
        }
        return result
    }

    private static func withMissingLetters(_ word: TextLine, fromPieces pieces: [TextLine]) -> TextLine {
        var start = 0
        let parts = pieces.map { piece in
            var part = word.part(start..<start + piece.characters.count)
            for (index, letter) in piece.characters.enumerated() where LETTERS_MISSING_IN_JAPANESE_READING.contains(letter) {
                part.characters[index] = letter
            }
            start += piece.characters.count
            return part
        }
        return parts.joinedWithSpaces()
    }

    private static func letterRuns(_ line: TextLine) -> [Range<Int>] {
        line.characters.indices.split { !line.characters[$0].isLatinLetter }
    }
}
