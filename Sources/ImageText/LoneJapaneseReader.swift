import CoreGraphics
import Foundation
import WordModel

struct LoneJapaneseReader {
    private let recognizer = TextRecognizer(
        languages: [LANGUAGE_CODES.JAPANESE], readsInPieces: false, detectsLanguage: false, correctsWords: false)

    func lines(insteadOf lines: [TextLine], in map: GrayMap) async throws -> [TextLine] {
        guard let ink = Self.inkOfLoneWord(in: map), Self.areOneWord(lines, ink: ink) else { return lines }
        var readings: [TextLine] = []
        for sentence in Self.SENTENCES {
            let sheet = SentenceSheet(map, ink: ink, sentence: sentence)
            readings.append(sheet.text(from: try await recognizer.lines(in: sheet.image)))
        }
        let isCertain = readings.allSatisfy { $0.text == readings[0].text && $0.isOnlyJapanese }
        let minLength = min(lines.flatMap(\.characters).count, Int(ink.lengthInThicknesses.rounded()))
        guard isCertain, readings[0].characters.count >= minLength else { return lines }
        return Self.isSameExceptKanaSize(lines.map(\.text).joined(), readings[0].text) ? lines : [readings[0]]
    }

    private static func isSameExceptKanaSize(_ text: String, _ other: String) -> Bool {
        let japanese = Locale(identifier: LANGUAGE_CODES.JAPANESE)
        return text.compare(other, options: .caseInsensitive, range: nil, locale: japanese) == .orderedSame
    }

    private static func inkOfLoneWord(in map: GrayMap) -> CGRect? {
        let strip = InkStrip(map, box: map.bounds)
        guard let ink = strip.inkBox, ink.lengthInThicknesses < LIMITS.MAX_LENGTH_IN_CHARACTERS,
            strip.ink.count(where: \.self) < Int(ink.width * ink.height)
        else { return nil }
        let word = map.cropped(to: ink)
        let row = ink.width > ink.height ? word : word.rotatedLeft()
        let parts = InkStrip(row, box: row.bounds).segments(maxGap: LIMITS.MAX_GAP_IN_THICKNESSES * ink.thickness)
        return parts.count == 1 ? ink : nil
    }

    private static func areOneWord(_ lines: [TextLine], ink: CGRect) -> Bool {
        let characters = lines.flatMap(\.characters)
        return !characters.contains(where: \.isWhitespace)
            && characters.count <= Int(ink.lengthInThicknesses.rounded(.up)) + LIMITS.MAX_EXTRA_CHARACTERS
            && lines.allSatisfy { ink.thickness < LIMITS.MAX_INK_THICKNESS_IN_LINE_THICKNESSES * $0.thickness }
    }
}
