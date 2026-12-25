import Capture
import Foundation
import Language
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionary.IS_BUILT, "\(TestDictionary.HOW_TO_BUILD)"))
struct AppModelTests {
    private let folder = TemporaryFolder()

    private func model(_ words: Word...) throws -> AppModel { try AppModel.forTests(in: folder, words: words) }

    @Test func tabsShowOnlyUsedLanguagesInUserOrder() throws {
        let model = try model(
            Word(language: "de", headword: "Haus"),
            Word(language: "en", headword: "house"),
            Word(language: "ja", headword: "家", needsReview: true))
        #expect(model.tabs == [.language("ja"), .language("en"), .language("de"), .review])
        #expect(model.count(in: .review) == 1)
    }

    @Test func otherLanguagesAreSortedByPolishName() throws {
        let model = try model()
        model.settings.userLanguages = ["ja"]
        let names = model.otherLanguages.map(Languages.name)
        #expect(names.count == Languages.ALL.count - 1)
        #expect(names == names.sorted())
        #expect(!names.contains("japoński"))
    }

    @Test func newWordOpensItsTab() throws {
        let model = try model(Word(language: "en", headword: "house"), Word(language: "ja", headword: "家"))
        #expect(model.tab == .language("ja"))
        #expect(model.selectedWord?.headword == "家")
    }

    @Test func captureReturnsOnlySavedWord() throws {
        let model = try model()
        var word: Word?
        var sentence: Word?
        model.step { word = $0.capture(Selection(text: "house")) }
        model.step { sentence = $0.capture(Selection(text: "The ferry was late again.")) }
        #expect(word != nil)
        #expect(word?.id == model.words.first?.id)
        #expect(sentence == nil)
        #expect(model.words.count == 1)
    }

    @Test func deletingLastWordRemovesTabAndUndoBringsItBack() throws {
        let model = try model(Word(language: "en", headword: "house"), Word(language: "ja", headword: "家"))
        model.step { $0.delete($0.selectedWord!) }
        #expect(model.tabs == [.language("en")])
        #expect(model.tab == .language("en"))
        model.undoManager.undo()
        #expect(model.words.count == 2)
        #expect(model.selectedWord?.headword == "家")
        model.undoManager.redo()
        #expect(model.words.map(\.headword) == ["house"])
    }

    @Test func undoAndRedoKeepNameOfAction() throws {
        let model = try model(Word(language: "en", headword: "house"))
        model.undoManager.undo()
        #expect(model.undoManager.redoActionName == "Dodanie słowa")
        model.undoManager.redo()
        #expect(model.undoManager.undoActionName == "Dodanie słowa")
    }

    @Test func editCanBeUndone() throws {
        let model = try model(Word(language: "en", headword: "house", meaning: "dom"))
        model.step { $0.change($0.words[0]) { $0.meaning = "chata" } }
        #expect(model.selectedWord?.meaning == "chata")
        model.undoManager.undo()
        #expect(model.selectedWord?.meaning == "dom")
    }

    @Test func undoingAddedSentenceKeepsEarlierEdit() throws {
        let model = try model(Word(language: "en", headword: "go", meaning: "iść"))
        model.step { $0.change($0.words[0]) { $0.meaning = "chodzić" } }
        model.step { $0.add(Word(language: "en", headword: "go", surface: "went", sentence: "She went home.")) }
        model.undoManager.undo()
        #expect(model.words[0].sentence.isEmpty)
        #expect(model.words[0].meaning == "chodzić")
        model.undoManager.redo()
        #expect(model.words[0].sentence == "She went home.")
        #expect(model.words[0].meaning == "chodzić")
    }

    @Test func confirmingLanguageDoesNotTouchCard() throws {
        let word = Word(language: "en", headword: "list", needsReview: true, modifiedAt: Date(timeIntervalSince1970: 1000))
        let model = try model(word)
        model.step { $0.confirmLanguage(of: $0.selectedWord!) }
        #expect(!model.words[0].needsReview)
        #expect(model.words[0].modifiedAt == word.modifiedAt)
    }

    @Test func machineTranslationIsMarked() throws {
        let model = try model(Word(language: "de", headword: "Zusammenhang"))
        let word = model.words[0]
        model.step { $0.changeLanguage(of: word, to: "nl") }
        model.setMachineTranslation("spóźnione, z niemieckiego", for: word)
        #expect(model.words[0].meaning.isEmpty)
        model.step { $0.setMachineTranslation("związek", for: $0.words[0]) }
        #expect(model.words[0].meaning == "związek")
        #expect(model.words[0].meaningSource == .machineTranslation)
    }

    @Test func editThatRepeatsAnotherWordIsRefused() throws {
        let model = try model(Word(language: "en", headword: "go"), Word(language: "en", headword: "went"))
        let failures = FailureLog(of: model)
        model.step { $0.change($0.selectedWord!) { $0.headword = "go" } }
        #expect(failures.messages == ["Masz już słowo „go” w tym języku."])
        #expect(model.words.contains { $0.headword == "went" })
    }

    @Test(arguments: [("zolw", "żółw"), ("KSIĄŻ", "książka"), ("トショ", "図書館"), ("bibliot", "図書館")])
    func searchIgnoresAccentsCaseAndKana(query: String, expected: String) throws {
        let model = try model(
            Word(language: "pl", headword: "żółw"),
            Word(language: "pl", headword: "książka"),
            Word(language: "ja", headword: "図書館", reading: "としょかん", meaning: "biblioteka"))
        model.searchText = query
        #expect(model.visibleWords.map(\.headword) == [expected])
    }

    @Test func wholeWordIsHighlightedInSentence() throws {
        let word = Word(language: "ja", headword: "いい", sentence: "いいえ、これでいいです。")
        let text = SentenceHighlight.text(word, places: try model().builder.places(of: word))
        let bold = text.runs.filter { $0.inlinePresentationIntent == .stronglyEmphasized }
        #expect(bold.map { String(text[$0.range].characters) } == ["いい"])
        #expect(text.runs.count == 3)
    }
}
