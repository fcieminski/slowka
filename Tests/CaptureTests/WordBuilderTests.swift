import Foundation
import Lexicon
import TestSupport
import Testing
import WordModel

@testable import Capture

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct WordBuilderTests {
    private let builder: WordBuilder

    init() throws { builder = WordBuilder(lexicon: try TestDictionaries.LEXICON.get(), userLanguages: ["ja", "en", "pl"]) }

    private func word(_ text: String, in context: String = "", offset: Int = 0) throws -> Word {
        try word(of: Selection(text: text, context: context, offset: offset))
    }

    private func word(of selection: Selection) throws -> Word {
        let result = try builder.build(selection)
        guard case .word(let word) = result else { throw UnexpectedResult(result: result) }
        return word
    }

    private func choice(_ text: String, in context: String = "") throws -> SentenceChoice {
        let result = try builder.build(Selection(text: text, context: context))
        guard case .sentence(let choice) = result else { throw UnexpectedResult(result: result) }
        return choice
    }

    @Test func inflectedJapaneseWordGetsDictionaryForm() throws {
        let word = try word("見つけました", in: "今日は晴れ。鍵を見つけました。よかった。")
        #expect(word.headword == "見つける")
        #expect(word.reading == "みつける")
        #expect(word.surface == "見つけました")
        #expect(word.sentence == "鍵を見つけました。")
        #expect(word.meaningSource == .dictionary)
    }

    @Test func phraseFromDictionaryIsOneWord() throws {
        #expect(try word("gave up").headword == "give up")
    }

    @Test func japaneseParticleIsLeftOut() throws {
        #expect(try word("時計を").headword == "時計")
    }

    @Test func selectedSentenceGivesChoiceOfWords() throws {
        let choice = try choice("She bought a light bag.")
        #expect(choice.pieces.filter(\.isWord).map(\.text) == ["She", "bought", "a", "light", "bag"])
        #expect(choice.pieces.map(\.text).joined() == choice.text)
        let bag = choice.pieces.last(where: \.isWord)!
        #expect(builder.word(in: choice.text, range: bag.range, origin: "").sentence == "She bought a light bag.")
    }

    @Test func repeatedWordGetsSentenceOfSelection() throws {
        let context = "The book\nThis book is old. I read a book in the train. No book here."
        let offset = context.utf16.count - "book in the train. No book here.".utf16.count
        #expect(try word("book", in: context, offset: offset).sentence == "I read a book in the train.")
    }

    @Test(arguments: [
        ("go", "She went home.", "went"), ("house", "House prices are rising.", "House"), ("見つける", "鍵を見つけました。", "見つけました"),
        ("go", "It is cold.", "go"),
    ])
    func typedSentenceMayHoldAnotherFormOfWord(text: String, sentence: String, form: String) throws {
        let word = try word(text, in: sentence)
        #expect(word.headword == text)
        #expect(word.surface == form)
        #expect(word.sentence == sentence)
    }

    @Test(arguments: ["a.m.", "(e.g.)", "U.S", "m.in."])
    func abbreviationWithFullStopsIsOneWord(text: String) throws { #expect(try word(text).meaningSource == .dictionary) }

    @Test func wordBrokenAtLineEndIsWhole() throws {
        let word = try word("imple-\nmentation", in: "The new imple-\nmentation is much faster.")
        #expect(word.surface == "implementation")
        #expect(word.sentence == "The new implementation is much faster.")
    }

    @Test func numbersAreNotWords() throws {
        #expect(try word("5. rozdział").headword == "rozdział")
        #expect(try choice("Mam 12 lat.").pieces.filter(\.isWord).map(\.text) == ["Mam", "lat"])
    }

    @Test(arguments: [
        ("拾い", "拾う"), ("見に", "見る"), ("書ける", "書く"), ("休み", "休み"), ("いた", "いる"), ("とり", "鳥"), ("発行されます", "発行する"), ("いたい", "痛い"),
        ("つめたい", "冷たい"), ("かいたい", "買う"),
        ("あした", "明日"), ("あさって", "明後日"), ("はじめて", "初めて"), ("かえって", "帰る"), ("おそう", "襲う"), ("かして", "貸す"), ("てつだった", "手伝う"),
        ("きって", "切手"), ("せんそう", "戦争"), ("ひたい", "額"),
        ("うで", "腕"), ("ふんだ", "踏む"), ("いえ", "家"), ("ひきます", "弾く"), ("まつ", "待つ"), ("さん", "さん"), ("そう", "そう"), ("て", "手"),
    ])
    func commonWordComesBeforeRareOne(form: String, headword: String) throws { #expect(try word(form).headword == headword) }

    @Test(arguments: [
        ("運", "荷物が重くて、一人で運べなかった。", "運べなかった", "運ぶ"), ("楽", "旅行はとても楽しかった。", "楽しかった", "楽しい"), ("持", "傘を持って行きましょう。", "持って", "持つ"),
        ("勉強", "毎日日本語を勉強しています。", "勉強", "勉強"), ("話", "その話を聞きました。", "話", "話"), ("運", "", "運", "運"),
    ])
    func selectedBeginningOfWordGivesWholeWord(selected: String, context: String, surface: String, headword: String) throws {
        let word = try word(selected, in: context)
        #expect(word.surface == surface)
        #expect(word.headword == headword)
        #expect(word.sentence == context)
    }

    @Test(arguments: [("すもう", "すもうを みる。", "相撲"), ("え", "きれいな えを かく。", "絵")])
    func nounIsChosenBeforeObjectParticle(form: String, sentence: String, headword: String) throws {
        #expect(try word(form, in: sentence).headword == headword)
    }

    @Test(arguments: CASES.HOMOGRAPHS)
    func neighbouringWordsTellSameSpellingApart(example: Homograph) throws {
        let word = try word(example.word, in: example.sentence)
        #expect(word.headword == example.headword)
        #expect(word.reading == example.reading)
    }

    @Test(arguments: CASES.INFLECTED_FORMS)
    func inflectedFormIsToldFromEntryOfSameSpelling(example: InflectedForm) throws {
        #expect(try word(example.word, in: example.sentence).headword == example.headword)
    }

    @Test(arguments: CASES.WORD_PLACES)
    func gapsCoverOnlyWholeWords(example: WordPlaces) {
        let word = Word(language: example.language, headword: example.word, sentence: example.sentence)
        let withGaps = builder.places(of: word).reversed().reduce(into: example.sentence) { text, place in
            text.replaceSubrange(place, with: "[…]")
        }
        #expect(withGaps == example.withGaps)
    }

    @Test func titleInImageIsNotPartOfSentence() throws {
        let text = "春の山を歩く人のための小さな案内と地図\n鍵を見つけました。"
        let range = try #require(text.range(of: "見つけました"))
        #expect(builder.word(in: text, range: range, origin: "").sentence == "鍵を見つけました。")
        let dragged = Selection(
            text: String(text[range]), context: text, offset: range.lowerBound.utf16Offset(in: text), joinsLines: false)
        #expect(try word(of: dragged).sentence == "鍵を見つけました。")
    }

    @Test func titleAboveTextIsNotPartOfSentence() throws {
        #expect(try word("猫", in: "動物\n猫が好きです。").sentence == "猫が好きです。")
    }

    @Test(arguments: [("ja", "図書館で本を読んで", "時計を見つけて"), ("en", "the cat walked over the bridge ", "and found a clock ")])
    func veryLongSentenceIsCutAroundWord(language: String, filling: String, middle: String) throws {
        let text = String(repeating: filling, count: 40) + middle + String(repeating: filling, count: 40)
        let word = try word(language == "ja" ? "時計" : "clock", in: text)
        #expect(word.language == language)
        #expect(word.sentence.contains(word.surface))
        #expect((200...300).contains(word.sentence.count))
        #expect(word.sentence.hasPrefix("…"))
        #expect(word.sentence.hasSuffix("…"))
        let range = try #require(text.range(of: word.surface))
        #expect(builder.word(in: text, range: range, origin: "").sentence == word.sentence)
    }

    @Test func longSentenceIsCutAroundSelectedPlace() throws {
        let text = "Light rain fell, " + String(repeating: "nobody came, ", count: 40) + "and she took a light bag."
        let offset = text.utf16.count - "light bag.".utf16.count
        #expect(try word("light", in: text, offset: offset).sentence.hasSuffix("nobody came, and she took a light bag."))
    }

    @Test func selectedFragmentKeepsItsWholeSentence() throws {
        let choice = try choice("入れて持ち帰った", in: "瓶に入れて持ち帰った。楽しかった。")
        #expect(choice.pieces.filter(\.isWord).map(\.text) == ["入れて", "持ち帰った"])
        #expect(choice.text == "瓶に入れて持ち帰った。")
    }

    @Test func furiganaPicksEntryWithItsReading() {
        let text = "辛い"
        let word = builder.word(in: text, range: text.startIndex..<text.endIndex, origin: "", furigana: "つら")
        #expect(word.reading == "つらい")
        #expect(word.spokenForm == .reading)
        #expect(builder.word(in: text, range: text.startIndex..<text.endIndex, origin: "").reading == "からい")
    }

    @Test func unknownWordIsKeptWithoutMeaning() throws {
        let word = try word("Blorptang")
        #expect(word.meaning.isEmpty)
        #expect(word.meaningSource == .none)
        #expect(word.headword == "Blorptang")
    }

    @Test func changingLanguageLooksUpAgain() throws {
        let english = try word("pet", in: "She has a pet.")
        #expect(english.language == "en")
        #expect(english.meaningSource == .dictionary)
        let polish = builder.changing(english, toLanguage: "pl")
        #expect(polish.id == english.id)
        #expect(polish.language == "pl")
        #expect(!polish.needsReview)
        #expect(polish.meaning != english.meaning)
        var own = english
        own.meaning = "mój opis"
        own.meaningSource = .user
        #expect(builder.changing(own, toLanguage: "pl").meaning == "mój opis")
    }

    @Test func onlyChosenDictionariesAreSearched() throws {
        let builder = WordBuilder(lexicon: try TestDictionaries.LEXICON.get(), userLanguages: ["en", "pl"])
        for (text, language) in [("ねこ", "ja"), ("학교", "ko")] {
            guard case .word(let word) = try builder.build(Selection(text: text)) else { return }
            #expect(word.language == language)
            #expect(word.meaning.isEmpty)
        }
    }

    @Test func savedWordKeepsItsFuriganaWithoutJapaneseDictionary() throws {
        let saved = Word(language: "ja", headword: "話す", reading: "はなす", sentence: "お母さんと日本語で話す。")
        let others = WordBuilder(lexicon: try TestDictionaries.LEXICON.get(), userLanguages: ["en", "pl"])
        #expect(others.sentencePieces(of: saved) == builder.sentencePieces(of: saved))
        #expect(others.entries(for: saved).isEmpty)
    }

    @Test func changingLanguageOfWordFromRemovedDictionaryUsesItsForm() throws {
        let english = Word(language: "en", headword: "come", surface: "comes")
        let others = WordBuilder(lexicon: try TestDictionaries.LEXICON.get(), userLanguages: ["ja", "pl"])
        #expect(others.changing(english, toLanguage: "es").headword == "comes")
    }

    @Test func changingLanguageKeepsCorrectedSpelling() throws {
        let builder = WordBuilder(lexicon: try TestDictionaries.LEXICON.get(), userLanguages: ["ja", "en", "pl", "de"])
        var misread = try word("Zusammenhnag")
        misread.headword = "Zusammenhang"
        let german = builder.changing(misread, toLanguage: "de")
        #expect(german.headword == "Zusammenhang")
        #expect(german.meaningSource == .dictionary)
        #expect(builder.changing(try word("went"), toLanguage: "de").headword == "went")
    }

    @Test func selectionWithoutWordsOrTooLongIsRefused() {
        #expect(throws: CaptureError.self) { try builder.build(Selection(text: " … 12 ")) }
        #expect(throws: CaptureError.self) { try builder.build(Selection(text: String(repeating: "słowo ", count: 200))) }
    }

    @Test(arguments: CASES.REPEATED_WORDS)
    func everyOccurrenceOfWordIsJudgedByItsOwnPlace(example: RepeatedWord) throws {
        let places = example.sentence.ranges(of: example.word)
        try #require(places.count == example.found.count)
        for (place, expected) in zip(places, example.found) {
            let clicked = builder.word(in: example.sentence, range: place, origin: "")
            let selected = try word(
                example.word, in: example.sentence, offset: place.lowerBound.utf16Offset(in: example.sentence))
            #expect([clicked.headword, clicked.partOfSpeech] == expected)
            #expect([selected.headword, selected.partOfSpeech] == expected)
        }
    }

    @Test func lineBreakBesideJapaneseWordKeepsLatinWordsApart() throws {
        let choice = try choice("The Japanese word 猫 means\nthe animal cat.")
        #expect(choice.text == "The Japanese word 猫 means the animal cat.")
        #expect(choice.pieces.filter(\.isWord).map(\.text) == ["The", "Japanese", "word", "猫", "means", "the", "animal", "cat"])
    }
}
