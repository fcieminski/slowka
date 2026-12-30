import CoreGraphics
import CoreText

struct SentenceSheet {
    let image: CGImage
    private let ink: CGRect
    private let drawnInk: CGRect
    private let textArea: CGRect
    private let isVertical: Bool

    init(_ map: GrayMap, ink: CGRect, sentence: Sentence) {
        let size = SIZES.CHARACTER
        let isWord = ink.lengthInThicknesses > LIMITS.MIN_WORD_LENGTH_IN_CHARACTERS
        let isVertical = isWord && ink.height > ink.width
        let inkLength = SIZES.INK * (isWord ? ink.lengthInThicknesses : 1)
        let scale = inkLength / max(ink.width, ink.height)
        func area(from start: CGFloat, length: CGFloat) -> CGRect {
            let area = CGRect(x: start, y: SIZES.MARGIN, width: length, height: size)
            return isVertical ? area.transposed : area
        }

        let textArea = area(from: SIZES.MARGIN + CGFloat(sentence.before.count) * size, length: max(size, inkLength))
        let textEnd = isVertical ? textArea.maxY : textArea.maxX
        let areas =
            sentence.before.indices.map { area(from: SIZES.MARGIN + CGFloat($0) * size, length: size) }
            + sentence.after.indices.map { area(from: textEnd + CGFloat($0) * size, length: size) }
        let drawnInk = CGRect(origin: textArea.center, size: .zero)
            .insetBy(dx: -ink.width * scale / 2, dy: -ink.height * scale / 2)

        self.ink = ink
        self.isVertical = isVertical
        self.textArea = textArea
        self.drawnInk = drawnInk
        image = Self.drawn(map, ink: ink, in: drawnInk, characters: Array(zip(sentence.before + sentence.after, areas)))
    }

    private static func drawn(
        _ map: GrayMap, ink: CGRect, in drawnInk: CGRect, characters: [(character: Character, area: CGRect)]
    ) -> CGImage {
        let sheet = characters.map(\.area).union.union(drawnInk)
        let size = CGSize(width: sheet.maxX + SIZES.MARGIN, height: sheet.maxY + SIZES.MARGIN)
        let context = GrayMap.context(width: Int(size.width), height: Int(size.height))
        context.setFillColor(gray: map.background, alpha: 1)
        context.fill(CGRect(origin: .zero, size: size))
        context.interpolationQuality = .high
        context.draw(map.cropped(to: ink).image, in: drawnInk.flipped(inHeight: size.height))
        let font = CTFontCreateWithName(FONT as CFString, SIZES.CHARACTER, nil)
        let shade: CGFloat = map.background < 0.5 ? 1 : 0
        for (character, area) in characters {
            let corner = area.flipped(inHeight: size.height).origin
            let origin = CGPoint(x: corner.x, y: corner.y + CTFontGetDescent(font))
            context.draw(String(character), font: font, shade: shade, at: origin)
        }
        return context.makeImage()!
    }

    func text(from lines: [TextLine]) -> TextLine {
        let found = lines.flatMap { zip($0.characters, $0.frames) }.filter { character, frame in
            !character.isWhitespace && textArea.contains(frame.center)
        }
        let toImage = drawnInk.transform(to: ink)
        return TextLine(
            characters: found.map(\.0), frames: found.map { $0.1.applying(toImage) }, isVertical: isVertical)
    }
}
