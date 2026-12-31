import AppKit
import SwiftUI
import Sync
import TestSupport
import Testing
import WordModel
import WordStore

@testable import SlowkaApp

extension TypingTests {
    @Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
    struct SyncSettingsTests {
        private static let EMAIL = "ala@example.com"
        private static let PASSWORD = "zielony rower"
        private static let PASSWORD_FIELD = 1

        private let folder = TemporaryFolder()
        private let serverFolder = TemporaryFolder()

        private func focusedField(in window: TypingWindow) -> NSTextField? {
            window.views(NSTextField.self).first { $0.currentEditor() != nil }
        }

        private func typeInFocusedField(_ text: String, in window: TypingWindow) async throws {
            let editor = try #require(focusedField(in: window)?.currentEditor() as? NSTextView)
            editor.insertText(text, replacementRange: editor.selectedRange())
            try await window.refresh()
        }

        @Test func typedAccountSendsWordsToTheUsualServer() async throws {
            let model = try AppModel.forTests(in: folder, words: [Word(language: "en", headword: "house")])
            let server = try WordStore(folder: serverFolder.url)
            let run = UUID()
            var signedIn: [SyncConnection] = []
            model.sync.signIn = {
                let connection = SyncConnection(server: $0, email: $1, token: $2)
                signedIn.append(connection)
                return connection
            }
            model.sync.exchange = { _, request in try server.answer(request, serverRun: run) }
            let window = try await TypingWindow(SyncDetails(sync: model.sync))
            try await typeInFocusedField(Self.EMAIL, in: window)
            _ = try await window.type(Self.PASSWORD, inField: Self.PASSWORD_FIELD)
            try await window.pressReturn()
            let usual = try #require(URL(string: SYNC_API.USUAL_ADDRESS))
            #expect(signedIn == [SyncConnection(server: usual, email: Self.EMAIL, token: Self.PASSWORD)])
            #expect(try server.words().map(\.headword) == ["house"])
        }

        @Test func returnWithoutPasswordDoesNotSignIn() async throws {
            let model = try AppModel.forTests(in: folder)
            var attempts = 0
            model.sync.signIn = { _, _, _ in
                attempts += 1
                throw SyncError.unreachable
            }
            let window = try await TypingWindow(SyncDetails(sync: model.sync))
            try await typeInFocusedField(Self.EMAIL, in: window)
            _ = try await window.type("", inField: Self.PASSWORD_FIELD)
            try await window.pressReturn()
            #expect(attempts == 0)
        }
    }
}
