import AppKit
import Capture
import Foundation
import SwiftUI
import Sync
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

@Suite(.enabled(if: PICTURES.FOLDER != nil, "\(PICTURES.HOW_TO_DRAW)"), .serialized)
struct WindowPictures {
    private let folder = TemporaryFolder()
    private let actions = WindowActions(openImage: {}, openFiles: { _ in })

    private func model(words: [Word]) throws -> AppModel {
        let model = try AppModel.forTests(in: folder, words: words.reversed())
        if let first = words.first { model.reveal([first]) }
        return model
    }

    @Test func emptyMainWindow() async throws {
        try await draw(MainView(model: model(words: []), actions: actions), size: PICTURES.MAIN_WINDOW_SIZE, "empty")
    }

    @Test(arguments: [false, true])
    func sentence(isDark: Bool) async throws {
        let model = try model(words: SAMPLE_WORDS.ALL)
        let view = VStack(alignment: .leading, spacing: 30) {
            ForEach(model.words) { WordSentenceView(model: model, word: $0) }
        }
        try await draw(view.padding(30), size: PICTURES.SENTENCES_SIZE, "sentences", isDark: isDark)
    }

    @Test(arguments: [false, true])
    func notices(isDark: Bool) async throws {
        let model = try model(words: SAMPLE_WORDS.ALL)
        let notices: [String: Notice] = [
            "notice-added": .added(SAMPLE_WORDS.JAPANESE),
            "notice-long": .added(SAMPLE_WORDS.LONG),
            "notice-known": .known(SAMPLE_WORDS.ENGLISH, gainedSentence: true),
            "notice-failure": .failure("W zaznaczeniu nie ma żadnego słowa."),
        ]
        for (name, notice) in notices {
            try await draw(NoticeView(notice: notice, model: model, open: { _ in }, close: {}), name, isDark: isDark)
        }
    }

    @Test(arguments: [false, true])
    func choiceOfWord(isDark: Bool) async throws {
        let model = try model(words: [])
        let selection = Selection(text: SAMPLE_WORDS.TWO_SENTENCES, origin: "Chrome")
        guard case .sentence(let choice) = try model.builder.build(selection) else {
            Issue.record("two sentences were taken for one word")
            return
        }
        try await draw(ChoiceView(choice: choice, model: model, close: {}), "choice", isDark: isDark)
    }

    @Test func export() async throws {
        let model = try model(words: SAMPLE_WORDS.ALL)
        try await draw(ExportView(model: model, words: Array(model.words.prefix(3))), "export")
    }

    @Test func synchronization() async throws {
        try await draw(SyncDetails(sync: model(words: []).sync), "synchronization")
    }

    @Test func dictionaries() async throws {
        let model = try model(words: [SAMPLE_WORDS.WITHOUT_DICTIONARY])
        try await draw(WordDetailView(model: model, word: model.words[0]), size: PICTURES.SENTENCES_SIZE, "no-dictionary")
        try await draw(DictionaryPicker(model: model), "dictionaries")
        model.settings.userLanguages.append("es")
        try await draw(LanguageSettings(model: model), size: PICTURES.SETTINGS_SIZE, "languages")
    }

    @Test(arguments: [false, true])
    func mainWindow(isDark: Bool) async throws {
        let view = try MainView(model: model(words: SAMPLE_WORDS.ALL), actions: actions)
        try await draw(view, size: PICTURES.MAIN_WINDOW_SIZE, "main", isDark: isDark)
    }

    @Test func smallestWindow() async throws {
        let view = try MainView(model: model(words: SAMPLE_WORDS.ALL), actions: actions)
        try await draw(view, size: MainView.LAYOUT.MIN_SIZE, "main-smallest", isDark: true)
    }

    @Test func connected() async throws {
        let model = try model(words: SAMPLE_WORDS.ALL)
        model.sync.signIn = { SyncConnection(server: $0, email: $1, token: $2) }
        model.sync.exchange = { _, _ in SyncReply(serverRun: UUID(), revision: 1, changes: []) }
        await model.sync.connect(to: SYNC_API.USUAL_ADDRESS, email: "ala@example.com", password: "token")
        try await draw(SyncDetails(sync: model.sync), "connected")
        model.sync.exchange = { _, _ in throw SyncError.unreachable }
        await model.sync.sync()
        try await draw(SyncDetails(sync: model.sync), "connected-problem")
    }

    private func draw(_ view: some View, size: CGSize? = nil, _ name: String, isDark: Bool = false) async throws {
        _ = NSApplication.shared
        let host = NSHostingView(rootView: view)
        let window = NSWindow(
            contentRect: CGRect(origin: .zero, size: size ?? host.fittingSize),
            styleMask: [.titled, .fullSizeContentView],
            backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)
        window.contentView = host
        window.setContentSize(size ?? host.fittingSize)
        try await Task.sleep(for: PICTURES.TIME_TO_DRAW)
        host.layoutSubtreeIfNeeded()
        try save(window, as: isDark ? "\(name)-dark.png" : "\(name).png")
        window.close()
    }

    private func save(_ window: NSWindow, as name: String) throws {
        let folder = try #require(PICTURES.FOLDER)
        let frame = try #require(window.contentView?.superview)
        let bitmap = try #require(frame.bitmapImageRepForCachingDisplay(in: frame.bounds))
        window.effectiveAppearance.performAsCurrentDrawingAppearance { frame.cacheDisplay(in: frame.bounds, to: bitmap) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try bitmap.representation(using: .png, properties: [:])?.write(to: folder.appending(path: name))
    }
}
