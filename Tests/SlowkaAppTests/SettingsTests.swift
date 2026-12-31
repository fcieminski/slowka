import AppKit
import SwiftUI
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct SettingsTests {
    private let folder = TemporaryFolder()

    private var file: URL { folder.url.appending(path: "settings.json") }

    @Test func settingsSurviveRestart() throws {
        let first = try AppModel.forTests(in: folder)
        first.settings.userLanguages = ["de", "pl"]
        first.settings.anki.reverseCard = true
        #expect(try AppModel.forTests(in: folder).settings == first.settings)
    }

    @Test func missingSettingsGetDefaults() throws {
        try Data(#"{"userLanguages": ["pl"], "anki": {"audio": false}}"#.utf8).write(to: file)
        let model = try AppModel.forTests(in: folder)
        var expected = AppSettings()
        expected.userLanguages = ["pl"]
        expected.anki.audio = false
        #expect(model.settings == expected)
        #expect(model.startNotice == nil)
    }

    @Test func damagedSettingsAreReported() throws {
        let first = try AppModel.forTests(in: folder, words: [Word(language: "en", headword: "house")])
        #expect(first.startNotice == nil)
        try Data("{ damaged".utf8).write(to: file)
        let second = try AppModel.forTests(in: folder)
        guard case .failure = second.startNotice else {
            Issue.record("no message about the settings")
            return
        }
        #expect(second.settings == AppSettings())
        #expect(second.words.count == 1)
        #expect(try String(contentsOf: folder.url.appending(path: "settings-damaged.json"), encoding: .utf8) == "{ damaged")
        #expect(try AppModel.forTests(in: folder).startNotice == nil)
    }

    @Test func changedCardsGetNewDate() throws {
        let model = try AppModel.forTests(in: folder)
        model.changeCards { $0.anki.reverseCard = true }
        #expect(model.settings.anki.changedAt > Date(timeIntervalSinceNow: -5))
    }

    @Test func settingsWindowShowsItsTabs() async throws {
        _ = NSApplication.shared
        let model = try AppModel.forTests(in: folder)
        let window = NSWindow(
            contentRect: .zero,
            styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(rootView: SettingsView(model: model))
        window.title = "Ustawienia"
        window.alphaValue = 0
        window.orderBack(nil)
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(700))
        let tabs = try #require(window.toolbar?.items)
        #expect(!tabs.isEmpty)
        #expect(tabs.allSatisfy { $0.isVisible })
    }
}
