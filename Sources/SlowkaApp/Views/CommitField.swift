import SwiftUI

struct CommitField: View {
    let prompt: String
    let value: String
    var font: Font = .body
    var isSuggestion = false
    let commit: (String) -> Void

    @State private var draft = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(prompt, text: $draft, axis: .vertical)
            .textFieldStyle(.plain)
            .font(font)
            .lineSpacing(4)
            .focused($isFocused)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                .quaternary.opacity(isFocused ? LAYOUT.FOCUSED_BACKGROUND_OPACITY : LAYOUT.BACKGROUND_OPACITY),
                in: .rect(cornerRadius: LAYOUT.CORNER)
            )
            .overlay {
                RoundedRectangle(cornerRadius: LAYOUT.CORNER)
                    .strokeBorder(COLORS.ACCENT.opacity(isFocused ? LAYOUT.FOCUSED_BORDER_OPACITY : 0))
            }
            .onAppear { draft = value }
            .onChange(of: value) { old, _ in valueChanged(from: old) }
            .onChange(of: isFocused) { if !isFocused { save() } }
            .onSubmit(save)
            .onDisappear(perform: save)
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in save() }
            .onReceive(NotificationCenter.default.publisher(for: NSWindow.willBeginSheetNotification)) { _ in save() }
            .onReceive(NotificationCenter.default.publisher(for: .wordsWillBeReceived)) { _ in commitTyped() }
    }

    private var typed: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func valueChanged(from old: String) {
        let isTyping = isFocused && draft != old
        if typed != value, !(isSuggestion && isTyping) { draft = value }
    }

    private func save() {
        commitTyped()
        draft = value
    }

    private func commitTyped() { if typed != value { commit(typed) } }
}
