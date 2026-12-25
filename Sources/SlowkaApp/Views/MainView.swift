import SwiftUI

struct MainView: View {
    @Bindable var model: AppModel
    let actions: WindowActions
    @State private var isAddingWord = false
    @State private var isExporting = false

    var body: some View {
        NavigationSplitView {
            WordListView(model: model)
                .navigationSplitViewColumnWidth(
                    min: LAYOUT.MIN_LIST_WIDTH, ideal: LAYOUT.IDEAL_LIST_WIDTH, max: LAYOUT.MAX_LIST_WIDTH)
        } detail: {
            detail
        }
        .searchable(text: $model.searchText, placement: .sidebar, prompt: "Szukaj po słowie, czytaniu i znaczeniu")
        .navigationTitle("Słówka")
        .toolbar { ToolbarItemGroup { buttons } }
        .sheet(isPresented: $isExporting) { ExportView(model: model) }
        .opensDroppedFiles(actions.openFiles)
        .tint(COLORS.ACCENT)
        .frame(minWidth: LAYOUT.MIN_SIZE.width, minHeight: LAYOUT.MIN_SIZE.height)
    }

    @ViewBuilder private var detail: some View {
        if let word = model.selectedWord {
            WordDetailView(model: model, word: word)
                .id(word.id)
        } else if model.words.isEmpty {
            WelcomeView(model: model, actions: actions)
        } else {
            ContentUnavailableView("Wybierz słowo z listy", systemImage: "character.book.closed")
        }
    }

    @ViewBuilder private var buttons: some View {
        Button("Wpisz słowo", systemImage: "plus") { isAddingWord = true }
            .help("Wpisz słowo ręcznie")
            .popover(isPresented: $isAddingWord, arrowEdge: .bottom) {
                AddWordView(model: model, isPresented: $isAddingWord)
            }
        Button("Czytaj obraz", systemImage: "text.viewfinder", action: actions.openImage)
            .help("Otwórz obraz albo PDF i klikaj słowa")
        Button("Eksportuj do Anki", systemImage: "square.and.arrow.up") { isExporting = true }
            .help("Utwórz karty Anki")
            .disabled(model.words.isEmpty)
        Button("Usuń słowo", systemImage: "trash", action: model.deleteSelected)
            .help("Usuń słowo. ⌘Z przywraca.")
            .disabled(model.selectedWord == nil)
    }
}
