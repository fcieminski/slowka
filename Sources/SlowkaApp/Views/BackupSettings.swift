import SwiftUI
import WordStore

struct BackupSettings: View {
    let model: AppModel
    @State private var backups: [WordBackup] = []
    @State private var chosen: WordBackup?

    private var isConfirming: Binding<Bool> {
        Binding {
            chosen != nil
        } set: { isShown in
            if !isShown { chosen = nil }
        }
    }

    var body: some View {
        Form {
            Section {
                LabeledContent {
                    Button("Pokaż w Finderze") { NSWorkspace.shared.activateFileViewerSelecting([model.backupFolderURL]) }
                        .disabled(backups.isEmpty)
                } label: {
                    Text(
                        "Kopia zapisuje się sama po każdej zmianie, jedna na dzień. Zostają kopie z ostatnich 30 dni, w których coś się zmieniło."
                    )
                    Text(
                        "Kopie są na tym samym dysku co słowa. Na wypadek awarii Maca włącz Time Machine albo co jakiś czas skopiuj ten folder w inne miejsce."
                    )
                }
            }
            Section("Kopie Twoich słów") {
                if backups.isEmpty {
                    Text(
                        model.words.isEmpty
                            ? "Pierwsza kopia powstanie razem z pierwszym słowem."
                            : "Nie ma żadnej kopii, bo nie udało się jej zapisać."
                    )
                    .foregroundStyle(.secondary)
                }
                ForEach(backups, content: row)
            }
        }
        .formStyle(.grouped)
        .onChange(of: model.words, initial: true) { backups = model.backups() }
        .confirmationDialog("Przywrócić słowa z tej kopii?", isPresented: isConfirming, presenting: chosen) { backup in
            Button("Przywróć") { model.restore(backup) }
        } message: { backup in
            Text("\(backup.summary). \(effects.joined(separator: " "))")
        }
    }

    private var effects: [String] {
        ["Obecny stan zapisze się najpierw jako osobna kopia, więc możesz do niego wrócić."]
            + (model.sync.connection == nil ? [] : ["Ta lista zastąpi też słowa na stronie i w telefonie."])
    }

    private func row(_ backup: WordBackup) -> some View {
        LabeledContent {
            Button("Przywróć…") { chosen = backup }
        } label: {
            Text(backup.title)
            Text(backup.details)
        }
    }
}
