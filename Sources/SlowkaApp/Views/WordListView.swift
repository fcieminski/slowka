import SwiftUI
import WordModel

struct WordListView: View {
    @Bindable var model: AppModel
    let export: ([Word]) -> Void

    private var isSearching: Bool { !model.searchText.isEmpty }

    private var showsLanguages: Bool { isSearching || model.tab == .review || model.tab == .learned }

    var body: some View {
        VStack(spacing: 0) {
            if !isSearching, !model.tabs.isEmpty { LanguageTabs(model: model) }
            List(selection: $model.selectedIDs) {
                ForEach(sections, id: \.title) { section in
                    Section(section.title) { ForEach(section.words, content: row) }
                }
            }
            .contextMenu(forSelectionType: Word.ID.self) { ids in menu(for: model.words(ids)) }
            .onDeleteCommand(perform: model.deleteSelected)
            .overlay {
                if isSearching, model.visibleWords.isEmpty { ContentUnavailableView.search(text: model.searchText) }
            }
        }
    }

    private func row(_ word: Word) -> some View {
        WordRow(word: word, showsLanguage: showsLanguages, showsLearned: isSearching)
    }

    @ViewBuilder private func menu(for words: [Word]) -> some View {
        if let word = words.first {
            if words.count == 1 { Button("Odsłuchaj") { model.speak(word) } }
            LearnedButton(model: model, words: words)
            Button("Eksportuj do Anki…") { export(words) }
            Divider()
            Button("Usuń", role: .destructive) { model.delete(words) }
        }
    }

    private var sections: [(title: String, words: [Word])] {
        let days = Dictionary(grouping: model.visibleWords) { Calendar.current.startOfDay(for: $0.createdAt) }
        return days.sorted { $0.key > $1.key }.map { (DayText.day($0.key).capitalizedFirst, $0.value) }
    }
}
