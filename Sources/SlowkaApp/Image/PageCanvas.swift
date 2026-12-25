import AppKit
import ImageText
import SwiftUI

struct PageCanvas: NSViewRepresentable {
    let image: CGImage
    let page: ImagePage?
    let saved: [Range<String.Index>]
    let wordAt: (String.Index) -> Range<String.Index>?
    let pick: (Range<String.Index>, _ isDragged: Bool) -> Void

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.contentView = CenteringClipView()
        scroll.documentView = PageCanvasView()
        scroll.allowsMagnification = true
        scroll.minMagnification = ZOOM.MIN
        scroll.maxMagnification = ZOOM.MAX
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = true
        scroll.autohidesScrollers = true
        scroll.backgroundColor = .underPageBackgroundColor
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        let canvas = scroll.documentView as! PageCanvasView
        let isNewImage = canvas.image !== image
        canvas.image = image
        canvas.page = page
        canvas.saved = saved
        canvas.wordAt = wordAt
        canvas.pick = pick
        if isNewImage {
            canvas.frame = CGRect(x: 0, y: 0, width: image.width, height: image.height)
            DispatchQueue.main.async { scroll.magnify(toFit: canvas.frame) }
        }
        canvas.needsDisplay = true
    }
}

private final class CenteringClipView: NSClipView {
    override func constrainBoundsRect(_ proposed: NSRect) -> NSRect {
        var bounds = super.constrainBoundsRect(proposed)
        guard let documentView else { return bounds }
        if bounds.width > documentView.frame.width { bounds.origin.x = (documentView.frame.width - bounds.width) / 2 }
        if bounds.height > documentView.frame.height { bounds.origin.y = (documentView.frame.height - bounds.height) / 2 }
        return bounds
    }
}
