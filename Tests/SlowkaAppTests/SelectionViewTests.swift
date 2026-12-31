import SwiftUI
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

extension TypingTests {
    @Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
    struct SelectionViewTests {
        private let folder = TemporaryFolder()

        private struct Host: View {
            let model: AppModel
            var body: some View { SelectionView(model: model, words: model.selectedWords, export: { _ in }) }
        }

        @Test func shortcutMarksWholeMixedSelection() async throws {
            let words = ["house", "tree"].map { Word(language: "en", headword: $0) }
            let model = try AppModel.forTests(in: folder, words: words)
            model.undoManager.groupsByEvent = true
            model.setLearned(true, for: [model.words[0]])
            model.searchText = "e"
            model.selectedIDs = Set(model.words.map(\.id))
            let window = try await TypingWindow(Host(model: model))
            try await window.pressCommand("u")
            #expect(model.words.map(\.isLearned) == [true, true])
            try await window.pressCommand("u")
            #expect(model.words.map(\.isLearned) == [false, false])
        }
    }
}
