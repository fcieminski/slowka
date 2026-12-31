import SwiftUI
import WordModel

struct WelcomeView: View {
    let model: AppModel
    let actions: WindowActions
    @State private var isAddingDictionary = false

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Dodaj pierwsze słowo")
                    .font(.system(size: LAYOUT.TITLE_FONT_SIZE, weight: .semibold, design: .serif))
                Text("Trafi do zakładki swojego języka, z polskim znaczeniem i wymową.")
                    .foregroundStyle(.secondary)
            }
            step(
                "character.cursor.ibeam",
                "Zaznacz słowo w dowolnym programie i naciśnij \(model.settings.captureHotKey.label)",
                "Na klawiaturze MacBooka dołóż fn. Działa też menu pod prawym przyciskiem: Usługi, Dodaj do \(APP.NAME).")
            step(
                "text.quote",
                "Zaznacz całe zdanie i naciśnij ten sam skrót",
                "Wybierzesz w nim słowo, a zdanie trafi na kartę.")
            step(
                "text.viewfinder",
                "Upuść tu obraz, skan albo PDF",
                "Klikaj słowa prosto na obrazie. Zrzut ekranu (⌃⇧⌘4) wklej tu przez ⌘V.")
            step(
                "books.vertical", "Wybierz słowniki", dictionaries)
            HStack {
                Button("Otwórz obraz albo PDF…", action: actions.openImage)
                Button("Dodaj słownik…") { isAddingDictionary = true }
            }
            .controlSize(.large)
        }
        .sheet(isPresented: $isAddingDictionary) { DictionaryPicker(model: model) }
        .padding(40)
        .frame(maxWidth: LAYOUT.MAX_WIDTH, maxHeight: .infinity, alignment: .leading)
        .frame(maxWidth: .infinity)
    }

    private var dictionaries: String {
        let ready = model.settings.userLanguages.filter(model.hasDictionary)
        return ready.isEmpty ? "Teraz nie masz żadnego." : "Teraz masz: \(Languages.names(ready))."
    }

    private func step(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(COLORS.ACCENT)
                .frame(width: LAYOUT.ICON_WIDTH)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
