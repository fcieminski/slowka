import AppKit

struct Sheet {
    struct Block {
        var text: String
        var area: CGRect
        var size: CGFloat = 28
        var isVertical = false
        var font = "HiraginoSans-W3"
        var spacing: CGFloat = 0.7
        var furiganaInk: NSColor?
    }

    var size: CGSize
    var ink = NSColor.black
    var paper: NSColor? = .white
    var blocks: [Block] = []

    private static var annotatedWord: Regex<(Substring, Substring, Substring)> { #/｛([^｜]*)｜([^｝]*)｝/# }

    static func withoutFurigana(_ text: String) -> String { text.replacing(annotatedWord) { $0.output.1 } }

    static func context(width: Int, height: Int) -> CGContext {
        CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    }

    func draw() -> CGImage {
        let context = Self.context(width: Int(size.width), height: Int(size.height))
        if let paper {
            context.setFillColor(paper.cgColor)
            context.fill(CGRect(origin: .zero, size: size))
        }
        for block in blocks {
            let progression = (block.isVertical ? CTFrameProgression.rightToLeft : .topToBottom).rawValue
            let area = CGRect(
                x: block.area.minX, y: size.height - block.area.maxY, width: block.area.width, height: block.area.height)
            let frame = CTFramesetterCreateFrame(
                CTFramesetterCreateWithAttributedString(attributed(block)), CFRange(), CGPath(rect: area, transform: nil),
                [kCTFrameProgressionAttributeName: progression] as CFDictionary)
            CTFrameDraw(frame, context)
        }
        return context.makeImage()!
    }

    private func attributed(_ block: Block) -> NSAttributedString {
        let spacing = NSMutableParagraphStyle()
        spacing.lineSpacing = block.size * block.spacing
        let style: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: block.font, size: block.size)!, .foregroundColor: ink, .paragraphStyle: spacing,
            NSAttributedString.Key(kCTVerticalFormsAttributeName as String): block.isVertical,
        ]
        let furiganaStyle = [kCTForegroundColorAttributeName: (block.furiganaInk ?? ink).cgColor] as CFDictionary
        let result = NSMutableAttributedString()
        var rest = block.text[...]
        while let match = rest.firstMatch(of: Self.annotatedWord) {
            result.append(NSAttributedString(string: String(rest[..<match.range.lowerBound]), attributes: style))
            let furigana = CTRubyAnnotationCreateWithAttributes(
                .auto, .auto, .before, String(match.output.2) as CFString, furiganaStyle)
            let annotated = style.merging([NSAttributedString.Key(kCTRubyAnnotationAttributeName as String): furigana]) { $1 }
            result.append(NSAttributedString(string: String(match.output.1), attributes: annotated))
            rest = rest[match.range.upperBound...]
        }
        result.append(NSAttributedString(string: String(rest), attributes: style))
        return result
    }
}

extension CGImage {
    func shaded(to darkest: CGFloat) -> CGImage {
        let context = Sheet.context(width: width, height: height)
        context.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height))
        context.setBlendMode(.multiply)
        let light = CGGradient(
            colorsSpace: context.colorSpace,
            colors: [NSColor.white.cgColor, NSColor(white: darkest, alpha: 1).cgColor] as CFArray,
            locations: nil)!
        context.drawLinearGradient(light, start: .zero, end: CGPoint(x: width, y: 0), options: [])
        return context.makeImage()!
    }
}
