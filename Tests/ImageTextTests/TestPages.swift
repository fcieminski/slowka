import CoreGraphics

@testable import ImageText

let READER = ImageReader(languages: ["ja", "en", "pl"])

extension TextLine {
    init(_ text: String, x: CGFloat = 0, y: CGFloat = 0, characterSize: CGSize = CGSize(width: 20, height: 20)) {
        let frames = text.indices.enumerated().map { number, _ in
            CGRect(origin: CGPoint(x: x + CGFloat(number) * characterSize.width, y: y), size: characterSize)
        }
        self.init(characters: Array(text), frames: frames, isVertical: false)
    }

    static func stacked(
        _ texts: [String], top: CGFloat = 20, spacing: CGFloat, characterSize: CGSize = CGSize(width: 20, height: 20)
    ) -> [TextLine] {
        texts.enumerated().map { TextLine($1, x: 20, y: top + CGFloat($0) * spacing, characterSize: characterSize) }
    }
}

extension PageLayout {
    static func text(_ lines: [TextLine]) -> String { String(PageLayout(lines, imageWidth: 600).glyphs.map(\.character)) }
}

extension ImagePage {
    func character(at x: Double, _ y: Double) -> Character? { index(at: CGPoint(x: x, y: y)).map { text[$0] } }
}
