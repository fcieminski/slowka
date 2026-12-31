import AppKit
import Capture
import ImageText
import SwiftUI
import WordModel

extension AppDelegate: NSWindowDelegate {
    @objc func showMainWindow() {
        let actions = WindowActions(
            openImage: { [weak self] in self?.openImage() },
            openFiles: { [weak self] in self?.openFiles($0) })
        let window =
            mainWindow
            ?? makeWindow(
                MainView(model: model, actions: actions),
                title: APP.NAME,
                size: MainView.LAYOUT.INITIAL_SIZE,
                savedFrame: SAVED_FRAMES.MAIN_WINDOW)
        mainWindow = window
        present(window)
    }

    @objc func showSettings() {
        let window =
            settingsWindow
            ?? makeWindow(
                SettingsView(model: model),
                title: "Ustawienia",
                size: SettingsView.LAYOUT.SIZE,
                savedFrame: SAVED_FRAMES.SETTINGS_WINDOW)
        window.styleMask.remove(.resizable)
        settingsWindow = window
        present(window)
    }

    @objc func openImage() {
        NSApp.activate()
        let dialog = NSOpenPanel()
        dialog.allowedContentTypes = ImageDocument.FILE_TYPES
        dialog.allowsMultipleSelection = true
        if dialog.runModal() == .OK { openFiles(dialog.urls) }
    }

    func openFiles(_ files: [URL]) {
        wasLaunchedByServiceOrFile = true
        for file in files { openDocument { try ImageDocument(file: file, reader: imageReader) } }
    }

    @objc func paste(_ sender: Any?) {
        let pasteboard = NSPasteboard.general
        let hasFile = pasteboard.availableType(from: [.fileURL]) != nil
        let hasWebImage = pasteboard.availableType(from: [.URL]) != nil && pasteboard.availableType(from: [.tiff, .png]) != nil
        if !hasFile, !hasWebImage, let text = pasteboard.string(forType: .string) {
            model.capture(Selection(text: text))
        } else {
            pasteImage()
        }
    }

    @objc func pasteImage() {
        let files =
            NSPasteboard.general.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        guard files.isEmpty else { return openFiles(files) }
        guard let image = NSImage(pasteboard: .general) else {
            return show(.failure("W schowku nie ma obrazu. Zrób zrzut ⌃⇧⌘4 i spróbuj jeszcze raz."))
        }
        openDocument { try ImageDocument(name: "Wklejony obraz", image: image, reader: imageReader) }
    }

    @objc func snipScreen() {
        guard ScreenSnip.isAllowed else {
            show(
                .failure(
                    """
                    Wycinanie ekranu wymaga zgody „Nagrywanie ekranu”. Bez niej zrób zrzut ⌃⇧⌘4 i wklej go w oknie \(APP.NAME).
                    """))
            ScreenSnip.requestPermission()
            return
        }
        let origin = frontApp.name
        Task {
            do {
                guard let image = try await ScreenSnip.take() else { return }
                openDocument { try ImageDocument(name: "Wycinek: \(origin)", image: image, reader: imageReader) }
            } catch {
                show(.failure(error.localizedDescription))
            }
        }
    }

    func windowWillClose(_ notification: Notification) {
        guard let closed = notification.object as? NSWindow else { return }
        closed.makeFirstResponder(nil)
        imageWindows.removeAll { $0 == closed }
        let others = ([mainWindow, settingsWindow] + imageWindows).compactMap { $0 }.filter { $0 != closed }
        if !others.contains(where: { $0.isVisible || $0.isMiniaturized }) { NSApp.setActivationPolicy(.accessory) }
    }

    func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? { model.undoManager }

    var imageReader: ImageReader { ImageReader(languages: model.settings.userLanguages) }

    private func openDocument(_ make: () throws -> ImageDocument) {
        model.attempt {
            let document = try make()
            let view = ImageWindowView(document: document, model: model) { [weak self] in self?.openFiles($0) }
            let window = makeWindow(view, title: document.name, size: ImageWindowView.initialSize(for: document.image))
            imageWindows.append(window)
            present(window)
        }
    }

    private func makeWindow(_ view: some View, title: String, size: CGSize, savedFrame: String? = nil) -> NSWindow {
        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false)
        window.contentViewController = NSHostingController(rootView: view)
        window.title = title
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.setContentSize(size)
        window.center()
        if let savedFrame { window.setFrameAutosaveName(savedFrame) }
        return window
    }

    private func present(_ window: NSWindow) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }
}
