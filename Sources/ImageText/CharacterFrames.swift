import CoreGraphics

enum CharacterFrames {
    static func repaired(_ frames: [CGRect], in box: CGRect, isVertical: Bool) -> [CGRect] {
        var frames = isVertical ? frames.map(\.transposed) : frames
        if let signs = signsOfShift(isVertical: isVertical) { undoShiftByOneCharacter(&frames, signs: signs) }
        divideWordFrames(&frames)
        fillMissing(&frames, in: isVertical ? box.transposed : box)
        return isVertical ? frames.map(\.transposed) : frames
    }

    private static func signsOfShift(isVertical: Bool) -> SignsOfShift? {
        guard #available(macOS 27, *) else { return SIGNS_OF_SHIFT.MACOS_26 }
        return isVertical ? nil : SIGNS_OF_SHIFT.MACOS_27
    }

    private static func undoShiftByOneCharacter(_ frames: inout [CGRect], signs: SignsOfShift) {
        let known = frames.indices.filter { !frames[$0].isNull }
        let found = known.map { frames[$0] }
        guard let typical = found.map(\.width).median, found.count > 1, found[0] != found[1],
            found[0].width > typical * signs.minFirstWidthInTypicalWidths,
            found[found.count - 1].width < typical * LIMITS.MAX_LAST_WIDTH_IN_TYPICAL_WIDTHS,
            shareOfOverlapping(found) >= signs.minShareOfOverlapping
        else { return }
        let (first, second) = found[0].divided(atDistance: found[0].width / 2, from: .minXEdge)
        for (index, frame) in zip(known, [first, second] + found.dropFirst().dropLast()) { frames[index] = frame }
    }

    private static func shareOfOverlapping(_ frames: [CGRect]) -> CGFloat {
        let overlapping = zip(frames, frames.dropFirst()).count {
            $0 != $1 && $0.maxX > $1.minX + LIMITS.MIN_OVERLAP_IN_PIXELS
        }
        return CGFloat(overlapping) / CGFloat(frames.count - 1)
    }

    private static func divideWordFrames(_ frames: inout [CGRect]) {
        var start = 0
        while start < frames.count {
            let word = frames[start]
            let end = frames[start...].firstIndex { $0 != word } ?? frames.count
            let count = CGFloat(end - start)
            for index in start..<end where !word.isNull {
                let x = word.minX + word.width * (CGFloat(index - start) / count)
                frames[index] = CGRect(x: x, y: word.minY, width: word.width * (1 / count), height: word.height)
            }
            start = end
        }
    }

    private static func fillMissing(_ frames: inout [CGRect], in box: CGRect) {
        for index in frames.indices where frames[index].isNull {
            let start = index > 0 ? frames[index - 1].maxX : box.minX
            let end = frames[index...].first { !$0.isNull }?.minX ?? box.maxX
            frames[index] = CGRect(x: start, y: box.minY, width: max(0, end - start), height: box.height)
        }
    }
}
