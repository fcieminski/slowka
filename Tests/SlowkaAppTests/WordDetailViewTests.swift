import SwiftUI
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

extension TypingTests {
    @Suite(.enabled(if: TestDictionary.IS_BUILT, "\(TestDictionary.HOW_TO_BUILD)"))
    struct WordDetailViewTests {
        private let folder = TemporaryFolder()

        private struct Host: View {
            let model: AppModel
            var body: some View {
                if let word = model.selectedWord {
                    WordDetailView(model: model, word: word)
                        .id(word.id)
                }
            }
        }

        @Test func meaningTypedBeforeShortcutIsSavedAndWordStaysLearned() async throws {
            let words = ["house", "tree"].map { Word(language: "en", headword: $0, meaning: "?") }
            let model = try AppModel.forTests(in: folder, words: words)
            model.undoManager.groupsByEvent = true
            let marked = try #require(model.selectedWord)
            let window = try await TypingWindow(Host(model: model))
            _ = try await window.type("chata")
            try await window.pressCommand("u")
            #expect(model.word(marked.id)?.meaning == "chata")
            #expect(model.word(marked.id)?.isLearned == true)
        }
    }
}
