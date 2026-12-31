import SwiftUI
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct ExportChoiceTests {
    private let folder = TemporaryFolder()

    private func model() throws -> AppModel {
        let words = ["go", "house", "tree"].enumerated().map {
            Word(language: "en", headword: $1, createdAt: Date(timeIntervalSince1970: Double($0)))
        }
        return try AppModel.forTests(in: folder, words: words)
    }

    @Test func windowStartsWithGivenWords() throws {
        let model = try model()
        let given = [model.words[0], model.words[2]]
        #expect(ExportView(model: model, words: given).words == given)
    }

    @Test func languageTurnsAllItsWordsOnAndOff() throws {
        let model = try model()
        let words = Set(model.words.map(\.id))
        var chosen: Set<Word.ID> = [model.words[0].id]
        let picker = ExportWordPicker(
            model: model,
            chosen: Binding {
                chosen
            } set: {
                chosen = $0
            })
        #expect(picker.areChosen(words).map(\.wrappedValue) == [false, true])
        for source in picker.areChosen(words) { source.wrappedValue = true }
        #expect(chosen == words)
        for source in picker.areChosen(words) { source.wrappedValue = false }
        #expect(chosen.isEmpty)
    }
}
