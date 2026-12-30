import CoreGraphics
import CoreText

extension CGContext {
    func draw(_ text: String, font: CTFont, shade: CGFloat, at origin: CGPoint) {
        let color = CGColor(gray: shade, alpha: 1)
        let style: [CFString: Any] = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: color]
        let styled = CFAttributedStringCreate(nil, text as CFString, style as CFDictionary)!
        textPosition = origin
        CTLineDraw(CTLineCreateWithAttributedString(styled), self)
    }
}
