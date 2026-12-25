import AppKit
import WordStore

public enum SlowkaApplication {
    private static var delegate: AppDelegate?

    public static func run() {
        let application = NSApplication.shared
        let frontApp = FrontApp()
        application.setActivationPolicy(.accessory)
        do {
            guard let model = try AppModel.openOfferingRestore(confirmRestore: confirmRestore) else { exit(EXIT_FAILURE) }
            delegate = AppDelegate(model: model, frontApp: frontApp)
        } catch {
            NSAlert(error: error).runModal()
            exit(EXIT_FAILURE)
        }
        application.delegate = delegate
        application.run()
    }

    private static func confirmRestore(of backup: WordBackup) -> Bool {
        let alert = NSAlert()
        alert.messageText = "Plik z Twoimi słowami jest uszkodzony, ale jest jego kopia."
        alert.informativeText = """
            Kopia: \(backup.summary).

            Po przywróceniu uszkodzony plik zostanie w tym samym folderze pod nazwą zaczynającą się od „slowka-damaged”.

            Folder: \(AppModel.defaultFolder.path)
            """
        alert.addButton(withTitle: "Przywróć kopię")
        alert.addButton(withTitle: "Zakończ")
        return alert.runModal() == .alertFirstButtonReturn
    }
}
