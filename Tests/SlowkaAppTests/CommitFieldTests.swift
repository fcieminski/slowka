import AppKit
import SwiftUI
import Testing

@testable import SlowkaApp

extension TypingTests {
    struct CommitFieldTests {
        private static let REFUSED = "zajęte"

        @Observable final class Saved {
            var text = "dom"
            var isSuggestion = false
        }

        private struct Host: View {
            let saved: Saved
            var body: some View {
                CommitField(prompt: "Znaczenie", value: saved.text, isSuggestion: saved.isSuggestion) {
                    if $0 != REFUSED { saved.text = $0 }
                }
            }
        }

        private let saved = Saved()

        private func typing(_ text: String) async throws -> (window: TypingWindow, editor: NSTextView) {
            let window = try await TypingWindow(Host(saved: saved))
            return (window, try await window.type(text))
        }

        @Test func returnKeySaves() async throws {
            let (window, _) = try await typing(" chata ")
            #expect(saved.text == "dom")
            try await window.pressReturn()
            #expect(saved.text == "chata")
        }

        @Test func leavingFieldSaves() async throws {
            let (window, _) = try await typing("chata")
            window.window.makeFirstResponder(nil)
            try await window.refresh()
            #expect(saved.text == "chata")
        }

        @Test func quittingSaves() async throws {
            let (window, _) = try await typing("chata")
            NotificationCenter.default.post(name: NSApplication.willTerminateNotification, object: NSApp)
            #expect(saved.text == "chata")
            window.window.close()
        }

        @Test func openingSheetSaves() async throws {
            let (window, _) = try await typing("chata")
            NotificationCenter.default.post(name: NSWindow.willBeginSheetNotification, object: window.window)
            #expect(saved.text == "chata")
        }

        @Test func receivingWordsSavesWithoutDisturbingTyping() async throws {
            let (window, editor) = try await typing("chata ")
            NotificationCenter.default.post(name: .wordsWillBeReceived, object: nil)
            #expect(saved.text == "chata")
            try await window.refresh()
            #expect(editor.string == "chata ")
        }

        @Test(arguments: [(true, "chata"), (false, "budynek")])
        func onlySuggestionGivesWayToTyping(isSuggestion: Bool, expected: String) async throws {
            let (window, editor) = try await typing("chata")
            saved.isSuggestion = isSuggestion
            saved.text = "budynek"
            try await window.refresh()
            #expect(editor.string == expected)
        }

        @Test func refusedChangeLeavesField() async throws {
            let (window, editor) = try await typing(Self.REFUSED)
            try await window.pressReturn()
            #expect(saved.text == "dom")
            #expect(editor.string == "dom")
        }
    }
}
