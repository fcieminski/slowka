import SwiftUI

struct SettingsView: View {
    let model: AppModel

    var body: some View {
        TabView {
            Tab("Ogólne", systemImage: "gearshape") { GeneralSettings(model: model) }
            Tab("Języki i głosy", systemImage: "globe") { LanguageSettings(model: model) }
            Tab("Synchronizacja", systemImage: "arrow.triangle.2.circlepath") { SyncSettings(sync: model.sync) }
            Tab("Kopie zapasowe", systemImage: "clock.arrow.circlepath") { BackupSettings(model: model) }
            Tab("Źródła", systemImage: "books.vertical") { SourceSettings(model: model) }
        }
        .frame(width: LAYOUT.SIZE.width, height: LAYOUT.SIZE.height)
        .tint(COLORS.ACCENT)
    }
}
