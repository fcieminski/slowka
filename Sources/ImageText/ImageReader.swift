import CoreGraphics
import WordModel

public struct ImageReader: Sendable {
    private let recognizer: TextRecognizer
    private let furiganaRecognizer = TextRecognizer(languages: [LANGUAGE_CODES.JAPANESE], readsInPieces: false)
    private let readsJapanese: Bool

    public init(languages: [String]) {
        recognizer = TextRecognizer(languages: languages)
        readsJapanese = languages.contains(LANGUAGE_CODES.JAPANESE)
    }

    public func prepare() async {
        _ = try? await recognizer.lines(in: PreparationPage.drawn())
    }

    public func read(_ original: CGImage) async throws -> ImagePage {
        let scale = Self.scale(upTo: 1, for: original)
        let cleaned = try await withoutFurigana(GrayMap.scaled(GrayMap.opaque(original), by: scale))
        var lines = cleaned.lines
        if readsJapanese {
            lines = try await MixedLines().repaired(lines, in: cleaned.map, scale: cleaned.scale)
        }
        if lines.isEmpty { lines = try await LoneTextReader(recognizer: recognizer).lines(in: cleaned.map) }
        if readsJapanese { lines = try await LoneJapaneseReader().lines(insteadOf: lines, in: cleaned.map) }
        guard !lines.isEmpty else { throw ImageReadError.nothingFound }
        let columns = ColumnSplitter.split(lines, on: cleaned.map)
        let glyphs = PageLayout(columns, imageWidth: cleaned.map.width).glyphs
        let readings = FuriganaAssigner.readings(from: cleaned.furiganaLines, for: glyphs)
        return ImagePage(glyphs, readings: readings, scale: 1 / scale)
    }

    private func withoutFurigana(_ image: CGImage) async throws -> CleanedImage {
        let map = GrayMap(image)
        var furigana = map.blank()
        let lines = try await recognizer.lines(in: image)
        var cleaned = CleanedImage(map: map, lines: try await addingMissedLines(to: lines, in: map, scale: 1))
        for _ in 0..<LIMITS.MAX_FURIGANA_REMOVALS {
            guard FuriganaRemover.moveFurigana(from: &cleaned.map, to: &furigana, lines: cleaned.lines) else { break }
            let furiganaLines = try await furiganaRecognizer.lines(
                in: furigana, scale: Self.scale(upTo: LIMITS.MAX_FURIGANA_SCALE, for: image))
            cleaned.scale = Self.scale(upTo: LIMITS.MAX_TEXT_SCALE, for: image)
            let lines = try await recognizer.lines(in: cleaned.map, scale: cleaned.scale)
            cleaned.lines = try await addingMissedLines(to: lines, in: cleaned.map, scale: LIMITS.MAX_TEXT_SCALE)
            guard furiganaLines.contains(where: { $0.characters.contains { $0.isLetter && $0.isKana } }) else { break }
            cleaned.furiganaLines = furiganaLines
        }
        return cleaned
    }

    private func addingMissedLines(to lines: [TextLine], in map: GrayMap, scale: CGFloat) async throws -> [TextLine] {
        guard !lines.contains(where: \.isVertical) else { return lines }
        var all = lines
        for area in UnreadAreas.find(in: map, lines: lines) {
            let known = all.map(\.box)
            all += try await recognizer.lines(in: map.cropped(to: area), scale: scale)
                .newLines(readIn: area, pageHeight: map.bounds.height, known: known)
                .filter { line in !line.isVertical && !known.contains { line.box.contains($0.center) } }
        }
        return all
    }

    private static func scale(upTo largest: CGFloat, for image: CGImage) -> CGFloat {
        min(largest, (LIMITS.MAX_PIXELS / CGFloat(image.width * image.height)).squareRoot())
    }
}
