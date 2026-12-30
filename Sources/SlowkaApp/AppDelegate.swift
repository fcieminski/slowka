import AppKit
import Capture
import SwiftUI
import WordModel

final class AppDelegate: NSObject, NSApplicationDelegate {
    let model: AppModel
    let frontApp: FrontApp
    var mainWindow: NSWindow?
    var settingsWindow: NSWindow?
    var imageWindows: [NSWindow] = []
    var wasLaunchedByServiceOrFile = false

    private let panel = FloatingPanel()
    private var statusItem: NSStatusItem?
    private var hotKeys: [HotKey] = []
    private var hadPermission = false

    init(model: AppModel, frontApp: FrontApp) {
        self.model = model
        self.frontApp = frontApp
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        model.showNotice = { [weak self] in self?.show($0) }
        model.showChoice = { [weak self] in self?.show($0) }
        NSApp.mainMenu = MainMenu.make(target: self)
        NSApp.servicesProvider = ServiceProvider(
            receiveText: { [weak self] in self?.receive($0) },
            receiveFiles: { [weak self] in self?.openFiles($0) })
        statusItem = makeStatusItem()
        registerHotKeys()
        observeHotKeys()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSUpdateDynamicServices()
        if let notice = model.startNotice { show(notice) }
        Task(priority: .utility) { await imageReader.prepare() }
        Task { await model.sync.keepSyncing() }
        guard !wasLaunchedAtLogin else { return }
        Task {
            try? await Task.sleep(for: TIMES.WAIT_FOR_SERVICE_OR_FILE)
            if !wasLaunchedByServiceOrFile { showMainWindow() }
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        refreshHotKeysIfPermissionChanged()
        model.sync.syncSoon()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showMainWindow()
        return false
    }

    func application(_ application: NSApplication, open urls: [URL]) { openFiles(urls) }

    private var wasLaunchedAtLogin: Bool {
        let event = NSAppleEventManager.shared().currentAppleEvent
        return event?.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem
    }

    private func makeStatusItem() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "character.book.closed", accessibilityDescription: "Słówka")
        item.menu = MainMenu.status(target: self)
        return item
    }

    private func observeHotKeys() {
        withObservationTracking {
            _ = (model.settings.captureHotKey, model.settings.snipHotKey)
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.registerHotKeys()
                self?.observeHotKeys()
            }
        }
    }

    private func registerHotKeys() {
        hotKeys = []
        hadPermission = SelectionReader.isAllowed
        hotKeys.append(HotKey(model.settings.snipHotKey) { [weak self] in self?.snipScreen() })
        if !isCaptureLeftToServicesMenu {
            hotKeys.append(HotKey(model.settings.captureHotKey) { [weak self] in self?.captureSelection() })
        }
    }

    private var isCaptureLeftToServicesMenu: Bool {
        !hadPermission && model.settings.captureHotKey == HOT_KEYS.SERVICES_MENU
    }

    private func refreshHotKeysIfPermissionChanged() {
        if SelectionReader.isAllowed != hadPermission { registerHotKeys() }
    }

    private func receive(_ text: String) {
        wasLaunchedByServiceOrFile = true
        refreshHotKeysIfPermissionChanged()
        let received = Selection(text: text, origin: frontApp.name)
        frontApp.reactivatePreviousApp()
        guard hadPermission, let app = frontApp.current else {
            model.capture(received)
            return
        }
        Task {
            if let selection = await SelectionReader.read(from: app), selection.text == text {
                model.capture(selection)
            } else {
                model.capture(received)
            }
        }
    }

    private func captureSelection() {
        refreshHotKeysIfPermissionChanged()
        guard SelectionReader.isAllowed else {
            show(.failure("Ten skrót wymaga zgody „Dostępność”. Bez niej działa tylko \(HOT_KEYS.SERVICES_MENU.label)."))
            SelectionReader.requestPermission()
            return
        }
        guard let app = NSWorkspace.shared.frontmostApplication else { return }
        Task {
            if let selection = await SelectionReader.read(from: app) {
                model.capture(selection)
            } else {
                model.capture(await ClipboardCopy.selection(in: app))
            }
        }
    }

    func show(_ notice: Notice) {
        let view = NoticeView(notice: notice, model: model, open: openWord, close: panel.close)
        let lifetime = if case .failure = notice { TIMES.FAILURE } else { TIMES.NOTICE }
        panel.show(view, lifetime: lifetime)
    }

    private func show(_ choice: SentenceChoice) {
        panel.show(ChoiceView(choice: choice, model: model, close: panel.close), lifetime: nil)
    }

    private func openWord(_ word: Word) {
        panel.close()
        model.reveal([word])
        showMainWindow()
    }
}
