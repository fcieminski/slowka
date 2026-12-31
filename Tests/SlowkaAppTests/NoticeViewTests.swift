import SwiftUI
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct NoticeViewTests {
    private let folder = TemporaryFolder()

    @Test func noticeShowsTranslationThatArrivesLater() throws {
        let model = try AppModel.forTests(in: folder, words: [Word(language: "de", headword: "Blorptang")])
        let added = model.words[0]
        let heightWithoutMeaning = height(of: .added(added), model)
        model.step { $0.setMachineTranslation("pierwsze\ndrugie\ntrzecie\nczwarte", for: added) }
        #expect(height(of: .added(added), model) > heightWithoutMeaning)
        #expect(height(of: .added(added), model) == height(of: .added(model.words[0]), model))
    }

    @Test func noticeIsClosedWithItsButton() async throws {
        var closed = 0
        let model = try AppModel.forTests(in: folder)
        let window = try await TypingWindow(
            NoticeView(notice: .failure("x"), model: model, open: { _ in }, close: { closed += 1 }))
        try await window.pressEscape()
        #expect(closed == 1)
    }

    private func height(of notice: Notice, _ model: AppModel) -> CGFloat {
        NSHostingView(rootView: NoticeView(notice: notice, model: model, open: { _ in }, close: {})).fittingSize.height
    }
}
