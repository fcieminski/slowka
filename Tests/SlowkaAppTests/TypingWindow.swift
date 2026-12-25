import AppKit
import SwiftUI
import Testing

final class TypingWindow {
    private enum KEYS {
        static let RETURN_CODE: UInt16 = 36
        static let RETURN = "\r"
    }

    private static let TIME_TO_REFRESH = Duration.milliseconds(150)

    let window: NSWindow

    init(_ view: some View) async throws {
        _ = NSApplication.shared
        window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 300, height: 80), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: view)
        try await refresh()
    }

    isolated deinit { window.close() }

    func refresh() async throws { try await Task.sleep(for: Self.TIME_TO_REFRESH) }

    func type(_ text: String, inField number: Int = 0) async throws -> NSTextView {
        let fields = Self.fields(in: try #require(window.contentView))
        try #require(fields.indices.contains(number))
        let editor = try await focus(fields[number])
        editor.selectAll(nil)
        editor.insertText(text, replacementRange: editor.selectedRange())
        try await refresh()
        return editor
    }

    private func focus(_ field: NSTextField) async throws -> NSTextView {
        window.makeFirstResponder(field)
        try await refresh()
        return try #require(field.currentEditor() as? NSTextView)
    }

    func pressReturn() async throws {
        let event = NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: window.windowNumber,
            context: nil,
            characters: KEYS.RETURN,
            charactersIgnoringModifiers: KEYS.RETURN,
            isARepeat: false,
            keyCode: KEYS.RETURN_CODE)
        window.sendEvent(try #require(event))
        try await refresh()
    }

    private static func fields(in view: NSView) -> [NSTextField] {
        if let field = view as? NSTextField { return [field] }
        return view.subviews.flatMap(fields)
    }
}
