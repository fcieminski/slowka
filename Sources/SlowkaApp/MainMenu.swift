import AppKit
import WordModel

enum MainMenu {
    static func make(target: AppDelegate) -> NSMenu {
        let windowMenu = menu(
            "Okno",
            [
                item("Zminimalizuj", #selector(NSWindow.performMiniaturize(_:)), key: "m"),
                item("Powiększ", #selector(NSWindow.performZoom(_:))),
            ])
        NSApp.windowsMenu = windowMenu
        let bar = NSMenu()
        bar.items = [appMenu(target: target), fileMenu(target: target), editMenu, windowMenu].map { menu in
            let holder = NSMenuItem(title: menu.title, action: nil, keyEquivalent: "")
            holder.submenu = menu
            return holder
        }
        return bar
    }

    static func status(target: AppDelegate) -> NSMenu {
        menu(
            "",
            [
                item("Pokaż słownik", #selector(AppDelegate.showMainWindow), target: target),
                .separator(),
                item("Wytnij fragment ekranu", #selector(AppDelegate.snipScreen), target: target),
                item("Czytaj obraz ze schowka", #selector(AppDelegate.pasteImage), target: target),
                item("Otwórz obraz albo PDF…", #selector(AppDelegate.openImage), target: target),
                .separator(),
                item("Ustawienia…", #selector(AppDelegate.showSettings), target: target),
                item("Zakończ", #selector(NSApplication.terminate(_:))),
            ])
    }

    private static func appMenu(target: AppDelegate) -> NSMenu {
        menu(
            APP.NAME,
            [
                item("O programie \(APP.NAME)", #selector(NSApplication.orderFrontStandardAboutPanel(_:))),
                .separator(),
                item("Ustawienia…", #selector(AppDelegate.showSettings), key: ",", target: target),
                .separator(),
                item("Ukryj \(APP.NAME)", #selector(NSApplication.hide(_:)), key: "h"),
                item("Zakończ \(APP.NAME)", #selector(NSApplication.terminate(_:)), key: "q"),
            ])
    }

    private static func fileMenu(target: AppDelegate) -> NSMenu {
        menu(
            "Plik",
            [
                item("Pokaż słownik", #selector(AppDelegate.showMainWindow), key: "0", target: target),
                item("Otwórz obraz albo PDF…", #selector(AppDelegate.openImage), key: "o", target: target),
                .separator(),
                item("Zamknij okno", #selector(NSWindow.performClose(_:)), key: "w"),
            ])
    }

    private static var editMenu: NSMenu {
        menu(
            "Edycja",
            [
                item("Cofnij", Selector(("undo:")), key: "z"),
                item("Ponów", Selector(("redo:")), key: "Z"),
                .separator(),
                item("Wytnij", #selector(NSText.cut(_:)), key: "x"),
                item("Kopiuj", #selector(NSText.copy(_:)), key: "c"),
                item("Wklej", #selector(NSText.paste(_:)), key: "v"),
                item("Zaznacz wszystko", #selector(NSText.selectAll(_:)), key: "a"),
            ])
    }

    private static func menu(_ title: String, _ items: [NSMenuItem]) -> NSMenu {
        let menu = NSMenu(title: title)
        menu.items = items
        return menu
    }

    private static func item(
        _ title: String, _ action: Selector, key: String = "", target: AppDelegate? = nil
    ) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target
        return item
    }
}
