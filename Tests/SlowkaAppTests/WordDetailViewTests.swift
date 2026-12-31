import SwiftUI
import Sync
import TestSupport
import Testing
import WordModel
import WordStore

@testable import SlowkaApp

extension TypingTests {
    @Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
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

        @Test func meaningBeingTypedSurvivesJoiningWithOlderEntry() async throws {
            let serverFolder = TemporaryFolder()
            let server = try WordStore(folder: serverFolder.url)
            try server.add(Word(language: "en", headword: "go", createdAt: Date(timeIntervalSinceNow: -60)))
            try SyncConnection(server: URL(string: "http://localhost:4280")!, email: "ala@example.com", token: "token")
                .save(to: folder.url.appending(path: SyncModel.FILES.CONNECTION))
            let model = try AppModel.forTests(in: folder, words: [Word(language: "en", headword: "go")])
            model.undoManager.groupsByEvent = true
            let run = UUID()
            model.sync.exchange = { try server.answer($1, serverRun: run) }
            let window = try await TypingWindow(Host(model: model))
            _ = try await window.type("chodzić")
            await model.sync.sync()
            try await window.refresh()
            #expect(model.selectedWord?.meaning == "chodzić" && model.words.count == 1)
            await model.sync.sync()
            #expect(try server.words() == model.words)
        }
    }
}
