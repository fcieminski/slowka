import CoreGraphics
import Testing

@testable import ImageText

struct CharacterFramesTests {
    @Test(arguments: [false, true]) func missingFirstAndLastFramesReachEndsOfLine(isVertical: Bool) {
        func frame(from start: CGFloat, to end: CGFloat) -> CGRect {
            let frame = CGRect(x: start, y: 10, width: end - start, height: 20)
            return isVertical ? frame.transposed : frame
        }
        let frames = CharacterFrames.repaired(
            [.null, frame(from: 120, to: 135), .null], in: frame(from: 100, to: 150), isVertical: isVertical)
        #expect(frames == [frame(from: 100, to: 120), frame(from: 120, to: 135), frame(from: 135, to: 150)])
    }

    @Test func shiftByOneCharacterIsUndone() {
        func frame(from start: CGFloat, width: CGFloat) -> CGRect { CGRect(x: start, y: 0, width: width, height: 10) }
        let real = [0, 10, 20, 30, 40].map { frame(from: $0, width: 10) }
        let shifted = [frame(from: 0, width: 24)] + real[2...].map { $0.union($0.offsetBy(dx: 4, dy: 0)) }
        let repaired = CharacterFrames.repaired(shifted + [frame(from: 50, width: 4)], in: .zero, isVertical: false)
        #expect(zip(repaired, real).allSatisfy { $0.contains($1.center) })
    }

    @Test func narrowLastCharacterIsNotShift() {
        let frames = [0, 14, 24, 34, 44].map { CGRect(x: $0, y: 0, width: 10, height: 10) }
        let line = [CGRect(x: 0, y: 0, width: 14, height: 10)] + frames[1...] + [CGRect(x: 54, y: 0, width: 3, height: 10)]
        #expect(CharacterFrames.repaired(line, in: .zero, isVertical: false) == line)
    }
}
