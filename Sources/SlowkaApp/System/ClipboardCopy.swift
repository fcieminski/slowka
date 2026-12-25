import AppKit
import ApplicationServices
import Capture

enum ClipboardCopy {
    static func selection(in app: NSRunningApplication) async -> Selection {
        let application = AXUIElementCreateApplication(app.processIdentifier)
        return Selection(text: await copiedText(from: application), origin: app.localizedName ?? "")
    }

    private static func copiedText(from application: AXUIElement) async -> String {
        guard let copy = copyItem(in: application) else { return "" }
        let pasteboard = NSPasteboard.general
        let saved = contents(of: pasteboard)
        let before = pasteboard.changeCount
        AXUIElementPerformAction(copy, kAXPressAction as CFString)
        for _ in 0..<LIMITS.CHECKS where pasteboard.changeCount == before {
            try? await Task.sleep(for: LIMITS.PAUSE_BETWEEN_CHECKS)
        }
        guard pasteboard.changeCount != before else { return "" }

        let text = pasteboard.text
        pasteboard.clearContents()
        pasteboard.writeObjects(saved)
        return text
    }

    private static func contents(of pasteboard: NSPasteboard) -> [NSPasteboardItem] {
        (pasteboard.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) { copy.setData(data, forType: type) }
            }
            return copy
        }
    }

    private static func copyItem(in application: AXUIElement) -> AXUIElement? {
        guard let bar: AXUIElement = application.value(kAXMenuBarAttribute) else { return nil }
        let items = children(of: bar).flatMap(children).flatMap(children)
        return items.first { item in
            let key: String? = item.value(kAXMenuItemCmdCharAttribute)
            let modifiers: Int? = item.value(kAXMenuItemCmdModifiersAttribute)
            return key == COPY_SHORTCUT.KEY && modifiers == COPY_SHORTCUT.ONLY_COMMAND
        }
    }

    private static func children(of element: AXUIElement) -> [AXUIElement] { element.value(kAXChildrenAttribute) ?? [] }
}
