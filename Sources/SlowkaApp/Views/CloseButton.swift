import SwiftUI

struct CloseButton: View {
    let close: () -> Void

    var body: some View {
        Button(action: close) {
            Label("Zamknij", systemImage: "xmark")
                .labelStyle(.iconOnly)
                .frame(width: LAYOUT.SIZE, height: LAYOUT.SIZE)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .keyboardShortcut(.cancelAction)
    }
}
