import WordModel
import SwiftUI

struct LanguageTabs: View {
    @Bindable var model: AppModel

    var body: some View {
        FlowLayout(spacing: 6, lineSpacing: 6) {
            ForEach(model.tabs, id: \.self) { tab in
                Button {
                    model.open(tab)
                } label: {
                    label(tab)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func label(_ tab: WordTab) -> some View {
        let isSelected = model.tab == tab
        let color = tab == .review ? COLORS.REVIEW : COLORS.ACCENT
        let background =
            isSelected
            ? AnyShapeStyle(color.opacity(LAYOUT.SELECTED_BACKGROUND_OPACITY))
            : AnyShapeStyle(.quaternary.opacity(LAYOUT.BACKGROUND_OPACITY))
        return HStack(spacing: 5) {
            Text(tab.title)
                .fontWeight(isSelected ? .semibold : .regular)
            Text("\(model.count(in: tab))")
                .foregroundStyle(isSelected ? AnyShapeStyle(color) : AnyShapeStyle(.secondary))
                .monospacedDigit()
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 5)
        .background(background, in: .capsule)
        .contentShape(.capsule)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
