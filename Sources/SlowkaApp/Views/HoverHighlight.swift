import SwiftUI

struct HoverHighlight<Highlight: ShapeStyle>: ViewModifier {
    let highlight: Highlight
    let corner: CGFloat
    @State private var isHovered = false

    func body(content: Content) -> some View {
        content
            .background(highlight.opacity(isHovered ? 1 : 0), in: .rect(cornerRadius: corner))
            .contentShape(.rect)
            .onHover { isHovered = $0 }
    }
}
