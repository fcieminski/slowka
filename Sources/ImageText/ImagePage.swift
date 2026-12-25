import CoreGraphics
import WordModel

public struct ImagePage: Sendable {
    public let text: String
    public let frames: [CGRect?]

    private let lineNumbers: [Int?]
    private let readings: [Reading]

    init(_ glyphs: [PageLayout.Glyph], readings: [Reading], scale: CGFloat) {
        let scaling = CGAffineTransform(scaleX: scale, y: scale)
        text = String(glyphs.map(\.character))
        frames = glyphs.map { $0.frame?.applying(scaling) }
        lineNumbers = glyphs.map(\.lineNumber)
        let scaled = readings.map { Reading(text: $0.text, frame: $0.frame.applying(scaling)) }
        self.readings = Self.addingFramesOfUnreadFurigana(to: scaled, characters: glyphs.map(\.character), frames: frames)
    }

    private static func addingFramesOfUnreadFurigana(
        to readings: [Reading], characters: [Character], frames: [CGRect?]
    ) -> [Reading] {
        let known = zip(readings, frames).compactMap { reading, frame in
            frame.flatMap { reading.frame.isNull ? nil : (furigana: reading.frame, kanji: $0) }
        }
        guard let x = known.map({ $0.furigana.midX - $0.kanji.midX }).median,
            let y = known.map({ $0.furigana.midY - $0.kanji.midY }).median,
            let thickness = known.map({ min($0.furigana.width, $0.furigana.height) }).median
        else { return readings }
        let isAbove = abs(y) > abs(x)
        return readings.indices.map { index in
            guard readings[index].frame.isNull, characters[index].isKanji, let kanji = frames[index] else {
                return readings[index]
            }
            let width = isAbove ? kanji.width : thickness
            let height = isAbove ? thickness : kanji.height
            let centerX = isAbove ? kanji.midX : kanji.midX + x
            let centerY = isAbove ? kanji.midY + y : kanji.midY
            return Reading(frame: CGRect(x: centerX - width / 2, y: centerY - height / 2, width: width, height: height))
        }
    }

    public func index(at point: CGPoint) -> String.Index? {
        let nearest = nearestCharacter(to: point)
        let withFurigana = zip(text.indices, readings).first { _, reading in
            guard reading.frame.contains(point), !reading.text.isEmpty || nearest?.distance != 0 else { return false }
            return reading.frame.center.distance(to: point) < nearest?.centerDistance ?? .infinity
        }
        return withFurigana?.0 ?? nearest?.index
    }

    private func nearestCharacter(to point: CGPoint) -> NearCharacter? {
        let near = zip(text.indices, frames).compactMap { index, frame -> NearCharacter? in
            guard let frame, !text[index].isWhitespace else { return nil }
            let distance = frame.distance(to: point)
            guard distance <= max(frame.width, frame.height) / 2 else { return nil }
            return NearCharacter(index: index, distance: distance, centerDistance: frame.center.distance(to: point))
        }
        return near.min { ($0.distance, $0.centerDistance) < ($1.distance, $1.centerDistance) }
    }

    public func furigana(for range: Range<String.Index>) -> String? {
        let reading = positions(of: range).map { readings[$0].text }.joined()
        return !reading.isEmpty && reading.unicodeScalars.allSatisfy(Script.isKana) ? reading : nil
    }

    public func frames(for range: Range<String.Index>) -> [CGRect] {
        var lines: [(number: Int, frame: CGRect)] = []
        for position in positions(of: range) {
            guard let frame = frames[position], let number = lineNumbers[position] else { continue }
            if let last = lines.last, last.number == number {
                lines[lines.count - 1].frame = last.frame.union(frame)
            } else {
                lines.append((number, frame))
            }
        }
        return lines.map(\.frame)
    }

    private func positions(of range: Range<String.Index>) -> Range<Int> {
        let start = text.distance(from: text.startIndex, to: range.lowerBound)
        return start..<(start + text.distance(from: range.lowerBound, to: range.upperBound))
    }
}
