import Capture
import Foundation
import Language
import TestSupport
import Testing
import WordModel

@testable import SlowkaApp

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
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
        #expect(names == names.sorted { $0.compare($1, locale: LOCALES.POLISH) == .orderedAscending })
        #expect(try #require(names.firstIndex(of: "łaciński")) < #require(names.firstIndex(of: "macedoński")))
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
        model.step { $0.deleteSelected() }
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

    @Test func learnedWordLeavesListAndCanComeBack() throws {
        let model = try model(
            Word(language: "en", headword: "house"),
            Word(language: "ja", headword: "家", needsReview: true),
            Word(language: "ja", headword: "木"),
            Word(language: "ja", headword: "水"))
        model.selectedIDs = Set(model.words.filter { ["家", "木"].contains($0.headword) }.map(\.id))
        model.step { $0.setLearned(true, for: $0.selectedWords) }
        #expect(model.tabs == [.language("ja"), .language("en"), .learned])
        #expect(model.visibleWords.map(\.headword) == ["水"])
        #expect(model.selectedWord?.headword == "水")

        model.undoManager.undo()
        #expect(model.tabs == [.language("ja"), .language("en"), .review])
        model.undoManager.redo()
        model.open(.learned)
        #expect(Set(model.visibleWords.map(\.headword)) == ["木", "家"])
        model.step { $0.setLearned(false, for: $0.visibleWords) }
        #expect(model.tab == .language("ja"))
        #expect(model.count(in: .language("ja")) == 3)
    }

    @Test func searchFindsLearnedWordsToo() throws {
        let model = try model(Word(language: "en", headword: "house"), Word(language: "en", headword: "horse"))
        model.step { $0.setLearned(true, for: [$0.words[0]]) }
        model.searchText = "ho"
        #expect(model.visibleWords.count == 2)
    }

    @Test func learnedWordCapturedAgainStaysLearned() throws {
        let model = try model(Word(language: "en", headword: "house"), Word(language: "en", headword: "tree"))
        model.step { $0.setLearned(true, for: $0.words) }
        model.step { $0.add(Word(language: "en", headword: "house", sentence: "A house.")) }
        #expect(model.tab == .learned)
        #expect(model.selectedWord?.headword == "house")
        #expect(model.selectedWord?.sentence == "A house.")
    }

    @Test func deletingManyWordsIsOneUndoStep() throws {
        let model = try model(
            Word(language: "en", headword: "house"), Word(language: "en", headword: "tree"), Word(language: "en", headword: "go"))
        model.selectedIDs = Set(model.words.filter { $0.headword != "house" }.map(\.id))
        model.step { $0.deleteSelected() }
        #expect(model.words.map(\.headword) == ["house"])
        #expect(model.selectedWord?.headword == "house")
        model.undoManager.undo()
        #expect(model.words.count == 3)
        #expect(Set(model.selectedWords.map(\.headword)) == ["go", "tree"])
    }

    @Test func undoOfDeletionSelectsOnlyVisibleWords() throws {
        let model = try model(Word(language: "en", headword: "house"), Word(language: "ja", headword: "家"))
        model.step { $0.delete($0.words) }
        model.undoManager.undo()
        #expect(model.selectedWords.count == 1)
        #expect(model.selectedWords == model.visibleWords)
    }

    @Test func editOfLearnedWordKeepsItLearned() throws {
        let model = try model(Word(language: "en", headword: "house"))
        let shown = model.words[0]
        model.step { $0.setLearned(true, for: [shown]) }
        model.step { $0.change(shown) { $0.meaning = "chata" } }
        #expect(model.words.map(\.meaning) == ["chata"])
        #expect(try AppModel.forTests(in: folder).words.map(\.isLearned) == [true])
    }

    @Test func changeOfLanguageKeepsWordLearned() throws {
        let model = try model(Word(language: "en", headword: "list"), Word(language: "en", headword: "house"))
        let word = try #require(model.words.first { $0.headword == "list" })
        model.step { $0.setLearned(true, for: [word]) }
        model.open(.learned)
        model.step { $0.changeLanguage(of: $0.selectedWord!, to: "pl") }
        #expect(model.tab == .learned)
        #expect(model.selectedWord?.language == "pl")
    }

    @Test func languageWithOnlyLearnedWordsHasNoTab() throws {
        let model = try model(Word(language: "en", headword: "house"))
        model.step { $0.setLearned(true, for: $0.words) }
        #expect(model.tabs == [.learned])
        #expect(model.tab == .learned)
    }

    @Test func markingLastWordOfLanguageInSearchKeepsItSelected() throws {
        let model = try model(Word(language: "ja", headword: "家"), Word(language: "en", headword: "house"))
        model.searchText = "hou"
        model.step { $0.setLearned(true, for: $0.selectedWords) }
        #expect(model.visibleWords.map(\.headword) == ["house"])
        #expect(model.selectedWord?.headword == "house")
    }

    @Test func undoLeavesWordsLearnedEarlier() throws {
        let model = try model(Word(language: "en", headword: "house"), Word(language: "en", headword: "tree"))
        let tree = try #require(model.words.first { $0.headword == "tree" })
        model.step { $0.setLearned(true, for: [tree]) }
        model.step { $0.setLearned(true, for: $0.words) }
        model.undoManager.undo()
        #expect(model.words.filter(\.isLearned).map(\.headword) == ["tree"])
    }

    @Test func deletedLearnedWordComesBackAsLearned() throws {
        let model = try model(Word(language: "en", headword: "house"), Word(language: "en", headword: "tree"))
        let tree = try #require(model.words.first { $0.headword == "tree" })
        model.step { $0.setLearned(true, for: [tree]) }
        model.open(.learned)
        model.step { $0.deleteSelected() }
        model.undoManager.undo()
        #expect(model.tab == .learned)
        #expect(model.visibleWords.map(\.headword) == ["tree"])
    }

    private func threeWords() throws -> AppModel {
        let words = ["go", "house", "tree"].enumerated().map {
            Word(language: "en", headword: $1, createdAt: Date(timeIntervalSince1970: Double($0)))
        }
        return try AppModel.forTests(in: folder, words: words)
    }

    @Test(arguments: [("go", "house"), ("house", "go"), ("tree", "house")])
    func selectionMovesToNeighbor(taken: String, neighbor: String) throws {
        let model = try threeWords()
        model.selectedIDs = Set(model.words.filter { $0.headword == taken }.map(\.id))
        model.step { $0.setLearned(true, for: $0.selectedWords) }
        #expect(model.selectedWord?.headword == neighbor)
    }

    @Test func changeOfOtherWordLeavesSelection() throws {
        let model = try threeWords()
        model.selectedIDs = [model.words[2].id]
        model.step { $0.setLearned(true, for: [$0.words[0]]) }
        #expect(model.selectedWord?.headword == "go")
    }

    @Test func manySelectedWordsAreNotOneWord() throws {
        let model = try threeWords()
        model.selectedIDs = Set(model.words.map(\.id))
        #expect(model.selectedWord == nil)
        #expect(model.selectedWords.count == 3)
    }

    @Test func exportTakesSelectionOrEverythingToLearn() throws {
        let model = try threeWords()
        model.step { $0.setLearned(true, for: [$0.words[0]]) }
        #expect(model.wordsToExport.map(\.headword) == ["house", "go"])
        model.selectedIDs = Set(model.words.filter { $0.headword != "house" }.map(\.id))
        #expect(model.wordsToExport.map(\.headword) == ["tree", "go"])
    }

    @Test func searchDropsSelectionOfManyWords() throws {
        let model = try model(Word(language: "en", headword: "house"), Word(language: "en", headword: "tree"))
        model.searchText = "h"
        #expect(model.selectedWord?.headword == "tree")
        model.selectedIDs = Set(model.words.map(\.id))
        model.searchText = "ho"
        #expect(model.selectedWords.isEmpty)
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
        let pieces = try model().builder.sentencePieces(of: word)
        #expect(pieces.map { $0.segments.map(\.base).joined() } == ["いいえ、これで", "いい", "です。"])
        #expect(pieces.map(\.isWord) == [false, true, false])
    }
}
