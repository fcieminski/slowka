import AppKit
import Testing

@testable import ImageText
@testable import SlowkaApp

struct PageCanvasViewTests {
    private static let CHARACTER_SIZE: CGFloat = 20

    private let window: NSWindow
    private let canvas = PageCanvasView()

    init() {
        window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 400, height: 100), styleMask: [], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = canvas
        canvas.wordAt = { [canvas] index in
            canvas.page.map { index..<$0.text.index(after: index) }
        }
    }

    private func page(_ text: String) -> ImagePage {
        let glyphs = text.enumerated().map { number, character in
            PageLayout.Glyph(
                character: character,
                frame: CGRect(
                    x: CGFloat(number) * Self.CHARACTER_SIZE, y: 0, width: Self.CHARACTER_SIZE, height: Self.CHARACTER_SIZE))
        }
        return ImagePage(glyphs, readings: [], scale: 1)
    }

    private func event(_ type: NSEvent.EventType, onCharacter number: Int) throws -> NSEvent {
        let point = CGPoint(x: (CGFloat(number) + 0.5) * Self.CHARACTER_SIZE, y: Self.CHARACTER_SIZE / 2)
        return try #require(
            NSEvent.mouseEvent(
                with: type,
                location: canvas.convert(point, to: nil),
                modifierFlags: [],
                timestamp: 0,
                windowNumber: window.windowNumber,
                context: nil,
                eventNumber: 0,
                clickCount: 1,
                pressure: 1))
    }

    @Test func draggingPicksEverythingBetweenWords() throws {
        var picked: [String] = []
        canvas.page = page("abcdef")
        canvas.pick = { [canvas] range, isDragged in
            picked.append("\(canvas.page?.text[range] ?? "") \(isDragged)")
        }
        canvas.mouseDown(with: try event(.leftMouseDown, onCharacter: 4))
        canvas.mouseDragged(with: try event(.leftMouseDragged, onCharacter: 2))
        canvas.mouseUp(with: try event(.leftMouseUp, onCharacter: 2))
        #expect(picked == ["cde true"])
    }

    @Test func turningPageDuringDragPicksNothing() throws {
        var hasPicked = false
        canvas.page = page("abcdef")
        canvas.pick = { _, _ in hasPicked = true }
        canvas.mouseDown(with: try event(.leftMouseDown, onCharacter: 5))
        canvas.page = page("猫")
        canvas.mouseDragged(with: try event(.leftMouseDragged, onCharacter: 0))
        canvas.mouseUp(with: try event(.leftMouseUp, onCharacter: 0))
        #expect(!hasPicked)
    }
}
