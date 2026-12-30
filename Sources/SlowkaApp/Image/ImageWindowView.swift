import AppKit
import Capture
import ImageText
import SwiftUI
import WordModel

struct ImageWindowView: View {
    let document: ImageDocument
    let model: AppModel
    let openFiles: ([URL]) -> Void
    @State private var marks: [Int: [Mark]] = [:]

    static func initialSize(for image: CGImage) -> CGSize {
        guard let screen = NSScreen.main else { return LAYOUT.MIN_INITIAL_SIZE }
        let scale = min(
            1 / screen.backingScaleFactor,
            screen.visibleFrame.width * LAYOUT.MAX_SHARE_OF_SCREEN / CGFloat(image.width),
            screen.visibleFrame.height * LAYOUT.MAX_SHARE_OF_SCREEN / CGFloat(image.height))
        return CGSize(
            width: max(LAYOUT.MIN_INITIAL_SIZE.width, CGFloat(image.width) * scale),
            height: max(LAYOUT.MIN_INITIAL_SIZE.height, CGFloat(image.height) * scale))
    }

    var body: some View {
        PageCanvas(image: document.image, page: page, saved: savedRanges, wordAt: word(at:), pick: pick(_:isDragged:))
            .overlay(alignment: .bottom) { status.padding(16) }
            .task(id: document.pageIndex) { await document.read() }
            .toolbar {
                if document.pageCount > 1 { ToolbarItemGroup { pageButtons } }
            }
            .opensDroppedFiles(openFiles)
            .navigationTitle(document.name)
            .frame(minWidth: LAYOUT.MIN_SIZE.width, minHeight: LAYOUT.MIN_SIZE.height)
    }

    @ViewBuilder private var pageButtons: some View {
        Button("Poprzednia strona", systemImage: "chevron.left") { document.turn(by: -1) }
            .keyboardShortcut(.leftArrow, modifiers: [])
            .disabled(document.pageIndex == 0)
        Text("\(document.pageIndex + 1) z \(document.pageCount)")
            .monospacedDigit()
        Button("Następna strona", systemImage: "chevron.right") { document.turn(by: 1) }
            .keyboardShortcut(.rightArrow, modifiers: [])
            .disabled(document.pageIndex == document.pageCount - 1)
    }

    @ViewBuilder private var status: some View {
        switch document.state {
        case .reading:
            ReadingStatus()
                .modifier(StatusCapsule())
        case .ready:
            if marks.isEmpty {
                Text("Kliknij słowo, żeby je dodać. Przeciągnij, żeby objąć kilka wyrazów.")
                    .modifier(StatusCapsule())
            }
        case .failed(let message):
            Text(message)
                .modifier(StatusCapsule())
        }
    }

    private var page: ImagePage? {
        if case .ready(let page) = document.state { page } else { nil }
    }

    private var savedRanges: [Range<String.Index>] {
        (marks[document.pageIndex] ?? []).filter { model.word($0.word) != nil }.map(\.range)
    }

    private func word(at index: String.Index) -> Range<String.Index>? {
        page.flatMap { model.builder.wordRange(in: $0.text, at: index) }
    }

    private func pick(_ range: Range<String.Index>, isDragged: Bool) {
        guard let page else { return }
        guard page.text[range].contains(where: \.isLetter) else {
            return model.showNotice(.failure(CaptureError.empty.localizedDescription))
        }
        guard let word = isDragged ? addSelection(range, on: page) : addWord(range, on: page) else { return }
        marks[document.pageIndex, default: []].append(Mark(range: range, word: word.id))
    }

    private func addSelection(_ range: Range<String.Index>, on page: ImagePage) -> Word? {
        model.capture(
            Selection(
                text: String(page.text[range]),
                context: page.text,
                offset: range.lowerBound.utf16Offset(in: page.text),
                joinsLines: false,
                origin: document.origin))
    }

    private func addWord(_ range: Range<String.Index>, on page: ImagePage) -> Word? {
        model.add(
            model.builder.word(in: page.text, range: range, origin: document.origin, furigana: page.furigana(for: range)))
    }
}

struct ReadingStatus: View {
    @State private var isSlow = false

    var body: some View {
        HStack(spacing: 8) {
            ProgressView()
                .controlSize(.small)
            Text(isSlow ? TEXTS.SLOW_READING : TEXTS.READING)
        }
        .task {
            try? await Task.sleep(for: TIMES.SLOW_READING)
            isSlow = true
        }
    }
}

private struct StatusCapsule: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.callout)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .glassEffect(.regular, in: .capsule)
    }
}
