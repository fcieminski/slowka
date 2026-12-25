import SwiftUI
import WordModel

struct WordListView: View {
    @Bindable var model: AppModel

    private var isSearching: Bool { !model.searchText.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            if !isSearching, !model.tabs.isEmpty { LanguageTabs(model: model) }
            List(selection: $model.selectedID) {
                ForEach(sections, id: \.title) { section in
                    Section(section.title) { ForEach(section.words, content: row) }
                }
            }
            .onDeleteCommand(perform: model.deleteSelected)
            .overlay {
                if isSearching, model.visibleWords.isEmpty { ContentUnavailableView.search(text: model.searchText) }
            }
        }
    }

    private func row(_ word: Word) -> some View {
        WordRow(word: word, showsLanguage: isSearching || model.tab == .review)
            .contextMenu {
                Button("Odsłuchaj") { model.speak(word) }
                Button("Usuń", role: .destructive) { model.delete(word) }
            }
    }

    private var sections: [(title: String, words: [Word])] {
        let days = Dictionary(grouping: model.visibleWords) { Calendar.current.startOfDay(for: $0.createdAt) }
        return days.sorted { $0.key > $1.key }.map { (DayText.day($0.key).capitalizedFirst, $0.value) }
    }
}
