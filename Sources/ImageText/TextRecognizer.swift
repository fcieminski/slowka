import CoreGraphics
import Foundation
import Vision
import WordModel

struct TextRecognizer {
    let languages: [String]
    var readsInPieces = true
    var detectsLanguage = true
    var correctsWords = true

    func lines(in map: GrayMap, scale: CGFloat) async throws -> [TextLine] {
        try await lines(in: GrayMap.scaled(map.image, by: scale)).map { $0.scaled(by: 1 / scale) }
    }

    func lines(in image: CGImage) async throws -> [TextLine] {
        guard readsInPieces, let textHeight = try await Self.smallTextHeight(in: image) else {
            return try await wholeLines(in: image)
        }
        let areas = Self.pieces(of: image, textHeight: textHeight)
        let read = try await withThrowingTaskGroup(of: (Int, [TextLine]).self) { group in
            for (index, area) in areas.enumerated() {
                group.addTask { (index, try await wholeLines(in: image.cropping(to: area)!)) }
            }
            return try await group.reduce(into: [Int: [TextLine]]()) { $0[$1.0] = $1.1 }
        }
        guard !read.values.joined().contains(where: \.isVertical) else { return try await wholeLines(in: image) }
        return areas.indices.reduce(into: []) { lines, index in
            lines += read[index]!.newLines(readIn: areas[index], pageHeight: CGFloat(image.height), known: lines.map(\.box))
        }
    }

    private static func smallTextHeight(in image: CGImage) async throws -> CGFloat? {
        let imageHeight = CGFloat(image.height)
        let boxes = try await DetectTextRectanglesRequest().perform(on: image)
        guard let textHeight = boxes.map({ $0.boundingBox.height * imageHeight }).median,
            textHeight > LIMITS.MIN_TEXT_HEIGHT_IN_PIXELS,
            textHeight < LIMITS.MAX_SMALL_TEXT_HEIGHT_IN_IMAGE_HEIGHTS * imageHeight
        else { return nil }
        return textHeight
    }

    private static func pieces(of image: CGImage, textHeight: CGFloat) -> [CGRect] {
        let page = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let height = LIMITS.PIECE_HEIGHT_IN_TEXT_HEIGHTS * textHeight
        let step = (LIMITS.PIECE_HEIGHT_IN_TEXT_HEIGHTS - LIMITS.PIECE_OVERLAP_IN_TEXT_HEIGHTS) * textHeight
        let end = max(1, page.height - LIMITS.PIECE_OVERLAP_IN_TEXT_HEIGHTS * textHeight)
        return stride(from: 0, to: end, by: step).map {
            CGRect(x: 0, y: $0, width: page.width, height: height).integral.intersection(page)
        }
    }

    private func wholeLines(in image: CGImage) async throws -> [TextLine] {
        let lines = try await recognizedLines(in: image)
        let hasUnwantedKorean = lines.contains { Script.hasHangul($0.text) } && !languages.contains(LANGUAGE_CODES.KOREAN)
        guard detectsLanguage, hasUnwantedKorean else { return Self.withShortLinesTurned(lines) }
        var withoutDetection = self
        withoutDetection.detectsLanguage = false
        let readAgain = try await withoutDetection.wholeLines(in: image)
        return Self.withShortLinesTurned(
            lines.flatMap { line in
                let box = line.box
                let replacements = readAgain.filter { box.contains($0.box.center) }
                return Script.hasHangul(line.text) && !replacements.isEmpty ? replacements : [line]
            })
    }

    private func recognizedLines(in image: CGImage) async throws -> [TextLine] {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = languages.map { Locale.Language(identifier: $0) }
        request.automaticallyDetectsLanguage = detectsLanguage
        request.usesLanguageCorrection = correctsWords
        let size = CGSize(width: image.width, height: image.height)
        return try await request.perform(on: image).compactMap { observation in
            let box = observation.boundingBox.toImageCoordinates(size, origin: .upperLeft)
            let candidates = observation.topCandidates(LIMITS.READ_CANDIDATES)
            guard let best = candidates.first else { return nil }
            var line = Self.line(best, box: box, imageSize: size)
            line.characters = Array(Self.withDashes(best.string, from: candidates.map(\.string)))
            line = line.withoutSpaceAtEnds
            return line.characters.isEmpty ? nil : line
        }
    }

    private static func withDashes(_ text: String, from candidates: [String]) -> String {
        candidates.last { $0.replacing(DASH, with: HYPHEN) == text } ?? text
    }

    private static func line(_ candidate: RecognizedText, box: CGRect, imageSize: CGSize) -> TextLine {
        let string = candidate.string
        let frames = string.indices.map { index -> CGRect in
            let next = string.index(after: index)
            guard !string[index].isWhitespace, let found = candidate.boundingBox(for: index..<next) else { return .null }
            return found.boundingBox.toImageCoordinates(imageSize, origin: .upperLeft)
        }
        let known = frames.filter { !$0.isNull }
        let first = known.first ?? box
        let last = known.last ?? box
        let isVertical = last.midY - first.midY > last.midX - first.midX
        return TextLine(
            characters: Array(string), frames: CharacterFrames.repaired(frames, in: box, isVertical: isVertical),
            isVertical: isVertical)
    }

    private static func withShortLinesTurned(_ lines: [TextLine]) -> [TextLine] {
        guard lines.isMostlyVertical else { return lines }
        return lines.map { line in
            let box = line.box
            let isShort = box.width < LIMITS.MAX_SHORT_LINE_WIDTH_IN_LINE_HEIGHTS * box.height
            guard isShort, line.characters.count == 1 || !line.isJapanese else { return line }
            var turned = line
            turned.isVertical = true
            return turned
        }
    }
}
