import CoreGraphics
import CoreText

enum PreparationPage {
    static func drawn() -> CGImage {
        let size = CGSize(width: SIZES.WIDTH, height: SIZES.LINE_HEIGHT * CGFloat(LINES.count))
        let context = GrayMap.context(width: Int(size.width), height: Int(size.height))
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(origin: .zero, size: size))
        let font = CTFontCreateUIFontForLanguage(.system, SIZES.CHARACTER, nil)!
        for (index, line) in LINES.enumerated() {
            let origin = CGPoint(x: SIZES.CHARACTER, y: SIZES.CHARACTER + CGFloat(index) * SIZES.LINE_HEIGHT)
            context.draw(line, font: font, shade: 0, at: origin)
        }
        return context.makeImage()!
    }
}
