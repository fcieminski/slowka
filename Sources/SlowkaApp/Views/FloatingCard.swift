import SwiftUI

struct FloatingCard: ViewModifier {
    let width: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(width: width, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: LAYOUT.CORNER))
            .tint(COLORS.ACCENT)
    }
}
