import AppKit
import SwiftUI
import Testing

final class TypingWindow {
    private enum KEYS {
        static let RETURN_CODE: UInt16 = 36
        static let RETURN = "\r"
        static let ESCAPE_CODE: UInt16 = 53
        static let ESCAPE = "\u{1B}"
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
        let fields = views(NSTextField.self).filter(\.isEditable)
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
        window.sendEvent(try keyDown(KEYS.RETURN, code: KEYS.RETURN_CODE))
        try await refresh()
    }

    func pressEscape() async throws {
        let isHandled = window.performKeyEquivalent(with: try keyDown(KEYS.ESCAPE, code: KEYS.ESCAPE_CODE))
        #expect(isHandled)
        try await refresh()
    }

    func pressCommand(_ letter: String) async throws {
        let isHandled = window.performKeyEquivalent(with: try keyDown(letter, modifiers: .command))
        #expect(isHandled)
        try await refresh()
    }

    private func keyDown(_ characters: String, code: UInt16 = 0, modifiers: NSEvent.ModifierFlags = []) throws -> NSEvent {
        try #require(
            NSEvent.keyEvent(
                with: .keyDown,
                location: .zero,
                modifierFlags: modifiers,
                timestamp: 0,
                windowNumber: window.windowNumber,
                context: nil,
                characters: characters,
                charactersIgnoringModifiers: characters,
                isARepeat: false,
                keyCode: code))
    }

    func views<Kind: NSView>(_ kind: Kind.Type) -> [Kind] { Self.views(kind, in: window.contentView) }

    private static func views<Kind: NSView>(_ kind: Kind.Type, in view: NSView?) -> [Kind] {
        if let found = view as? Kind { return [found] }
        return (view?.subviews ?? []).flatMap { views(kind, in: $0) }
    }
}
