import SwiftUI

struct SyncButton: View {
    let sync: SyncModel
    @State private var isShowingDetails = false

    var body: some View {
        Button("Synchronizuj", systemImage: sync.problem == nil ? ICONS.USUAL : ICONS.PROBLEM) {
            isShowingDetails = true
            Task { await sync.sync() }
        }
        .labelStyle(.titleAndIcon)
        .symbolEffect(.rotate, isActive: sync.isWorking)
        .help(sync.connection == nil ? TEXTS.NOT_CONNECTED : TEXTS.CONNECTED)
        .popover(isPresented: $isShowingDetails, arrowEdge: .bottom) {
            SyncDetails(sync: sync)
        }
    }
}

struct SyncDetails: View {
    let sync: SyncModel

    var body: some View {
        SyncSettings(sync: sync)
            .scrollDisabled(true)
            .frame(width: LAYOUT.WIDTH)
            .fixedSize(horizontal: false, vertical: true)
    }
}
