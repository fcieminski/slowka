import CoreGraphics
import WordModel

struct TextLine {
    var characters: [Character]
    var frames: [CGRect]
    var isVertical: Bool

    var text: String { String(characters) }
    var box: CGRect { frames.union }

    var thickness: CGFloat { isVertical ? box.width : box.height }

    var isOnlyJapanese: Bool { characters.allSatisfy(\.isUnspaced) }

    var isJapanese: Bool {
        let japanese = characters.count(where: \.isUnspaced)
        return japanese > 0 && japanese >= characters.count(where: \.isLatinLetter)
    }

    func part(_ indices: some Sequence<Int>) -> TextLine {
        TextLine(characters: indices.map { characters[$0] }, frames: indices.map { frames[$0] }, isVertical: isVertical)
    }

    var withoutSpaceAtEnds: TextLine {
        let visible = characters.indices.filter { !characters[$0].isWhitespace }
        return part(visible.isEmpty ? 0..<0 : visible.first!..<(visible.last! + 1))
    }

    func mapFrames(_ transform: (CGRect) -> CGRect) -> TextLine {
        TextLine(characters: characters, frames: frames.map(transform), isVertical: isVertical)
    }

    func scaled(by scale: CGFloat) -> TextLine {
        mapFrames { $0.applying(CGAffineTransform(scaleX: scale, y: scale)) }
    }

    func moved(by offset: CGPoint) -> TextLine {
        mapFrames { $0.offsetBy(dx: offset.x, dy: offset.y) }
    }

    func horizontalFrames(imageWidth: Int) -> [CGRect] {
        guard isVertical else { return frames }
        return frames.map { CGRect(x: $0.minY, y: CGFloat(imageWidth) - $0.maxX, width: $0.height, height: $0.width) }
    }

    func isCut(by area: CGRect, pageHeight: CGFloat) -> Bool {
        let box = box
        let isCutAbove = area.minY > 0 && box.minY < area.minY + LIMITS.CUT_EDGE_TOLERANCE_IN_PIXELS
        let isCutBelow = area.maxY < pageHeight && box.maxY > area.maxY - LIMITS.CUT_EDGE_TOLERANCE_IN_PIXELS
        return isCutAbove || isCutBelow
    }
}

extension [TextLine] {
    var isMostlyVertical: Bool {
        let vertical = filter(\.isVertical).reduce(0) { $0 + $1.characters.count }
        return vertical * 2 > reduce(0) { $0 + $1.characters.count }
    }

    func newLines(readIn area: CGRect, pageHeight: CGFloat, known: [CGRect]) -> [TextLine] {
        map { $0.moved(by: area.origin) }.filter { line in
            let center = line.box.center
            return !line.isCut(by: area, pageHeight: pageHeight) && !known.contains { $0.contains(center) }
        }
    }

    func joinedWithSpaces() -> TextLine {
        dropFirst().reduce(into: self[0]) { line, word in
            let last = line.frames.last!
            let width = Swift.max(0, word.frames[0].minX - last.maxX)
            line.characters += [" "] + word.characters
            line.frames += [CGRect(x: last.maxX, y: last.minY, width: width, height: last.height)] + word.frames
        }
    }
}
