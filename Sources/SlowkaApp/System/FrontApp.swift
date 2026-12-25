import AppKit

final class FrontApp {
    private(set) var current: NSRunningApplication?
    private var observers: [NSObjectProtocol] = []
    private var activatedAt: TimeInterval?
    private var serviceCalledAt: TimeInterval?

    init() {
        remember(NSWorkspace.shared.frontmostApplication)
        observers = [
            NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didActivateApplicationNotification,
                object: nil,
                queue: .main
            ) { [weak self] notification in
                let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                MainActor.assumeIsolated { self?.remember(app) }
            },
            NotificationCenter.default.addObserver(
                forName: NSApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.activatedAt = ProcessInfo.processInfo.systemUptime
                    self?.undoActivationCausedByService()
                }
            },
        ]
    }

    var name: String { current?.localizedName ?? "" }

    private func remember(_ app: NSRunningApplication?) {
        if let app, app != .current { current = app }
    }

    func reactivatePreviousApp() {
        serviceCalledAt = ProcessInfo.processInfo.systemUptime
        undoActivationCausedByService()
    }

    private func undoActivationCausedByService() {
        guard NSApp.isActive, let current, let activatedAt, let serviceCalledAt,
            abs(activatedAt - serviceCalledAt) < Self.SERVICE_ACTIVATION_WINDOW_SECONDS
        else { return }
        self.serviceCalledAt = nil
        NSApp.yieldActivation(to: current)
        current.activate(from: .current)
    }
}
