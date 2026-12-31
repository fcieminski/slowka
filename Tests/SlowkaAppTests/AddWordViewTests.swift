import SwiftUI
import TestSupport
import Testing

@testable import SlowkaApp

extension TypingTests {
    @Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
    struct AddWordViewTests {
        private enum FIELDS {
            static let WORD = 0
            static let SENTENCE = 1
        }

        @Observable final class Popover { var isPresented = true }

        private struct Host: View {
            let model: AppModel
            @Bindable var popover: Popover
            var body: some View { AddWordView(model: model, isPresented: $popover.isPresented) }
        }

        private let folder = TemporaryFolder()
        private let popover = Popover()

        @Test func returnWithoutWordKeepsTypedSentence() async throws {
            let model = try AppModel.forTests(in: folder)
            let failures = FailureLog(of: model)
            let window = try await TypingWindow(Host(model: model, popover: popover))
            let editor = try await window.type("The ferry was late.", inField: FIELDS.SENTENCE)
            try await window.pressReturn()
            #expect(popover.isPresented)
            #expect(editor.string == "The ferry was late.")
            #expect(failures.messages.isEmpty)
        }

        @Test func returnSavesTypedWord() async throws {
            let model = try AppModel.forTests(in: folder)
            model.undoManager.groupsByEvent = true
            let window = try await TypingWindow(Host(model: model, popover: popover))
            _ = try await window.type("house", inField: FIELDS.WORD)
            try await window.pressReturn()
            #expect(!popover.isPresented)
            #expect(model.words.map(\.headword) == ["house"])
        }
    }
}
