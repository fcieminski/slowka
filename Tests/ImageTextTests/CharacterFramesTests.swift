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
}
