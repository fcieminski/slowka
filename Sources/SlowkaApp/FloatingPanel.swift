import AppKit
import SwiftUI

final class FloatingPanel {
    private(set) var panel: NSPanel?
    private let pointer: () -> CGPoint
    private var hiding: Task<Void, Never>?
    private var clickMonitors: [Any?] = []

    init(pointer: @escaping () -> CGPoint = { NSEvent.mouseLocation }) {
        self.pointer = pointer
    }

    func show(_ content: some View, lifetime: Duration?) {
        close()
        let panel = makePanel(NSHostingView(rootView: content))
        panel.orderFrontRegardless()
        self.panel = panel
        if let lifetime {
            hide(after: lifetime)
        } else {
            hideOnOutsideClick(panel)
        }
    }

    func close() {
        hiding?.cancel()
        clickMonitors.compactMap { $0 }.forEach(NSEvent.removeMonitor)
        clickMonitors = []
        panel?.close()
        panel = nil
    }

    private func makePanel(_ content: NSView) -> NSPanel {
        let panel = KeyPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.contentView = content
        panel.setContentSize(content.fittingSize)
        panel.setFrameOrigin(origin(for: panel.frame.size))
        return panel
    }

    private func hide(after lifetime: Duration) {
        hiding = Task {
            try? await Task.sleep(for: lifetime)
            while !Task.isCancelled, panel?.frame.contains(pointer()) == true {
                try? await Task.sleep(for: TIMES.EXTRA_WHILE_POINTED_AT)
            }
            if !Task.isCancelled { close() }
        }
    }

    private func hideOnOutsideClick(_ panel: NSPanel) {
        panel.makeKey()
        let clicks: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown]
        clickMonitors = [
            NSEvent.addGlobalMonitorForEvents(matching: clicks) { [weak self] _ in self?.close() },
            NSEvent.addLocalMonitorForEvents(matching: clicks) { [weak self] event in
                if event.window !== panel { self?.close() }
                return event
            },
        ]
    }

    private func origin(for size: CGSize) -> CGPoint {
        let cursor = pointer()
        let screen = NSScreen.screens.first { $0.frame.contains(cursor) } ?? NSScreen.main
        guard let area = screen?.visibleFrame.insetBy(dx: LAYOUT.SCREEN_MARGIN, dy: LAYOUT.SCREEN_MARGIN) else { return cursor }
        let below = cursor.y - LAYOUT.CURSOR_DISTANCE - size.height
        let above = min(cursor.y + LAYOUT.CURSOR_DISTANCE, area.maxY - size.height)
        let centered = cursor.x - size.width / 2
        return CGPoint(x: min(max(centered, area.minX), area.maxX - size.width), y: below >= area.minY ? below : above)
    }
}

private final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}
