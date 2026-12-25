import AppKit
import ImageText

final class PageCanvasView: NSView {
    var image: CGImage?
    var page: ImagePage? { didSet { pageChanged(from: oldValue) } }
    var saved: [Range<String.Index>] = []
    var wordAt: (String.Index) -> Range<String.Index>? = { _ in nil }
    var pick: (Range<String.Index>, _ isDragged: Bool) -> Void = { _, _ in }

    private var highlight: Range<String.Index>? {
        didSet { if highlight != oldValue { needsDisplay = true } }
    }
    private var pressed: Range<String.Index>?
    private var hovered: String.Index?

    override var isFlipped: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private func pageChanged(from old: ImagePage?) {
        highlight = nil
        guard page?.text != old?.text else { return }
        pressed = nil
        hovered = nil
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let image, let context = NSGraphicsContext.current?.cgContext else { return }
        context.saveGState()
        context.translateBy(x: 0, y: bounds.height)
        context.scaleBy(x: 1, y: -1)
        context.interpolationQuality = .high
        context.draw(image, in: bounds)
        context.restoreGState()

        guard let page else { return }
        for range in saved { mark(range, on: page, opacity: MARKER.SAVED_OPACITY) }
        if let highlight { mark(highlight, on: page, opacity: MARKER.HIGHLIGHT_OPACITY) }
    }

    private func mark(_ range: Range<String.Index>, on page: ImagePage, opacity: CGFloat) {
        MARKER.COLOR.withAlphaComponent(opacity).setFill()
        for frame in page.frames(for: range) {
            let size = min(frame.width, frame.height)
            let padding = size * MARKER.PADDING_IN_CHARACTER_SIZES
            let corner = size * MARKER.CORNER_IN_CHARACTER_SIZES
            NSBezierPath(roundedRect: frame.insetBy(dx: -padding, dy: -padding), xRadius: corner, yRadius: corner).fill()
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        let options: NSTrackingArea.Options = [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect]
        addTrackingArea(NSTrackingArea(rect: .zero, options: options, owner: self))
    }

    override func mouseMoved(with event: NSEvent) {
        let index = characterIndex(event)
        guard index != hovered else { return }
        hovered = index
        highlight = index.flatMap(wordAt)
        (highlight == nil ? NSCursor.arrow : NSCursor.pointingHand).set()
    }

    override func mouseExited(with event: NSEvent) {
        hovered = nil
        highlight = nil
        NSCursor.arrow.set()
    }

    override func mouseDown(with event: NSEvent) {
        pressed = characterIndex(event).flatMap(wordAt)
        highlight = pressed
    }

    override func mouseDragged(with event: NSEvent) {
        guard let pressed, let current = characterIndex(event).flatMap(wordAt) else { return }
        highlight = min(pressed.lowerBound, current.lowerBound)..<max(pressed.upperBound, current.upperBound)
    }

    override func mouseUp(with event: NSEvent) {
        if let pressed, let highlight { pick(highlight, highlight != pressed) }
        pressed = nil
    }

    private func characterIndex(_ event: NSEvent) -> String.Index? { page?.index(at: convert(event.locationInWindow, from: nil)) }
}
