import Capture
import SwiftUI

struct ChoiceView: View {
    let choice: SentenceChoice
    let model: AppModel
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Kliknij słowo, które chcesz zapisać")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Zamknij", systemImage: "xmark", action: close)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .keyboardShortcut(.cancelAction)
            }
            ScrollView {
                FlowLayout(lineSpacing: 5) {
                    ForEach(choice.pieces, content: pieceView)
                }
                .font(.system(size: LAYOUT.FONT_SIZE))
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: LAYOUT.MAX_TEXT_HEIGHT)
            .fixedSize(horizontal: false, vertical: true)
        }
        .modifier(FloatingCard(width: LAYOUT.WIDTH))
    }

    @ViewBuilder private func pieceView(_ piece: SentenceChoice.Piece) -> some View {
        if piece.isWord {
            Button {
                model.add(model.builder.word(in: choice.text, range: piece.range, origin: choice.origin))
            } label: {
                Text(piece.text)
                    .padding(.horizontal, 2)
                    .modifier(
                        HoverHighlight(
                            highlight: COLORS.ACCENT.opacity(LAYOUT.HOVERED_WORD_OPACITY), corner: LAYOUT.WORD_CORNER))
            }
            .buttonStyle(.plain)
        } else {
            Text(piece.text)
                .foregroundStyle(.secondary)
        }
    }
}
