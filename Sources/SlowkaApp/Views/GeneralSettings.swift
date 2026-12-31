import ServiceManagement
import SwiftUI
import WordModel

struct GeneralSettings: View {
    @Bindable var model: AppModel
    @State private var startsAtLogin = SMAppService.mainApp.status == .enabled
    @State private var canReadSentences = SelectionReader.isAllowed
    @State private var canSnip = ScreenSnip.isAllowed

    var body: some View {
        Form {
            Section("Skróty") {
                hotKeyPicker("Dodaj zaznaczone słowo", selection: $model.settings.captureHotKey, other: model.settings.snipHotKey)
                hotKeyPicker("Wytnij fragment ekranu", selection: $model.settings.snipHotKey, other: model.settings.captureHotKey)
            }
            Section("Zgody") {
                permission(
                    "Dostępność",
                    detail:
                        "Zdanie wokół zaznaczonego słowa zapisze się samo. Bez zgody zaznacz całe zdanie i kliknij w nim słowo.",
                    isGranted: canReadSentences,
                    request: SelectionReader.requestPermission)
                permission(
                    "Nagrywanie ekranu",
                    detail: """
                        Potrzebne tylko do wycinania fragmentu ekranu. Bez zgody zrób zrzut ⌃⇧⌘4 i wklej go w oknie \(APP.NAME).
                        """,
                    isGranted: canSnip,
                    request: ScreenSnip.requestPermission)
            }
            Section {
                Toggle("Uruchamiaj przy logowaniu", isOn: Binding(get: { startsAtLogin }, set: { setStartsAtLogin($0) }))
            }
        }
        .formStyle(.grouped)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            canReadSentences = SelectionReader.isAllowed
            canSnip = ScreenSnip.isAllowed
        }
    }

    private func hotKeyPicker(_ title: String, selection: Binding<KeyCombination>, other: KeyCombination) -> some View {
        Picker(title, selection: selection) {
            ForEach(HOT_KEYS.CHOICES.filter { $0 != other }) { combination in
                Text(combination.label)
                    .tag(combination)
            }
        }
    }

    private func permission(_ title: String, detail: String, isGranted: Bool, request: @escaping () -> Void) -> some View {
        LabeledContent {
            if isGranted {
                Label("Nadana", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Button("Nadaj…", action: request)
            }
        } label: {
            Text(title)
            Text(detail)
        }
    }

    private func setStartsAtLogin(_ isOn: Bool) {
        model.attempt { try isOn ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister() }
        startsAtLogin = SMAppService.mainApp.status == .enabled
    }
}
