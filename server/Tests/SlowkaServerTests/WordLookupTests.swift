import Capture
import Foundation
import Hummingbird
import Testing

@testable import SlowkaServer

@Suite struct WordLookupTests {
    private let lookup: WordLookup

    init() throws { lookup = WordLookup(lexicon: try TestDictionaries.LEXICON.get(), languages: ["ja", "en"]) }

    @Test func wordGetsMeaningAndReading() throws {
        let card = try #require(try lookup.look(up: "図書館").card)
        #expect(card.word.headword == "図書館")
        #expect(card.word.reading == "としょかん")
        #expect(card.word.meaning.contains("biblioteka"))
        #expect(card.ruby.map(\.ruby).joined() == "としょかん")
    }

    @Test(arguments: [
        ("昨日、図書館で本を二冊借りました。", "借りました", "借りる"),
        ("😀 昨日、図書館で本を二冊借りました。", "借りました", "借りる"),
        ("She borrowed two books yesterday. I was not there.", "borrowed", "borrow"),
        ("Let's watch a film.", "watch", "watch"),
    ]) func clickedWordIsFoundInItsSentence(_ text: String, _ clicked: String, _ headword: String) throws {
        let choice = try #require(try lookup.look(up: text).choice)
        #expect(choice.pieces.map(\.text).joined() == choice.text)
        let piece = try #require(choice.pieces.first { $0.text == clicked })
        let card = try lookup.card(at: PlaceRequest(text: choice.text, start: piece.start, length: piece.length))
        #expect(card.word.headword == headword)
        #expect(card.word.surface == clicked)
        #expect(!card.word.meaning.isEmpty)
        #expect(card.sentence.contains { $0.isWord })
        #expect(["ja", "en"].contains(card.word.language))
    }

    @Test(arguments: [(-1, 2), (0, 0), (3, 5), (0, Int.max), (Int.max, 1), (3, 1)])
    func placeOutsideTextIsRejected(_ start: Int, _ length: Int) {
        let place = PlaceRequest(text: "犬と猫", start: start, length: length)
        #expect(throws: HTTPError.self) { try lookup.card(at: place) }
    }

    @Test(arguments: ["。犬", "Ⓐ 犬がいる。"]) func placeWithoutLetterIsRejected(_ text: String) throws {
        #expect(throws: CaptureError.empty) { try lookup.card(at: PlaceRequest(text: text, start: 0, length: 1)) }
        let pieces = try lookup.look(up: "Ⓐ 犬がいる。").choice?.pieces
        #expect(pieces?.contains { $0.isWord && $0.text == "Ⓐ" } == false)
    }

    @Test func wordKnownInManyChosenLanguagesOffersThemAll() throws {
        let lookup = WordLookup(lexicon: try TestDictionaries.LEXICON.get(), languages: ["en", "es", "pl"])
        let card = try #require(try lookup.look(up: "pan").card)
        #expect(Set([card.word.language] + card.otherEntries.map(\.language)) == ["en", "es", "pl"])
        let spanish = try #require(card.otherEntries.first { $0.language == "es" })
        #expect(spanish.meaning.contains("chleb"))
        var own = spanish
        own.meaning = "pieczywo"
        own.meaningSource = .user
        for word in [spanish, own] { #expect(lookup.card(of: word).otherEntries.contains { $0.language == "pl" }) }
    }

    @Test(arguments: [
        ("abuelos", "Ayer fuimos al mercado con mis abuelos.", "es", "abuelo"),
        ("market", "Yesterday we went to the market with my grandparents.", "en", "market"),
        ("rynek", "Wczoraj poszliśmy na rynek z dziadkami.", "pl", "rynek"),
        ("市場", "昨日、祖父と市場へ行きました。", "ja", "市場"),
    ]) func sentenceShowsWhichChosenLanguageIsMeant(
        _ clicked: String, _ sentence: String, _ language: String, _ headword: String
    ) throws {
        let lookup = WordLookup(lexicon: try TestDictionaries.LEXICON.get(), languages: ["ja", "en", "pl", "es"])
        let place = NSRange(try #require(sentence.range(of: clicked)), in: sentence)
        let card = try lookup.card(at: PlaceRequest(text: sentence, start: place.location, length: place.length))
        #expect(card.word.language == language)
        #expect(card.word.headword == headword)
        #expect(!card.word.needsReview)
    }

    @Test func otherEntriesDifferFromTheChosenOne() throws {
        let card = try #require(try lookup.look(up: "借りました").card)
        let other = try #require(card.otherEntries.first)
        #expect(other.meaning != card.word.meaning || other.headword != card.word.headword)
        #expect(lookup.card(of: other).otherEntries.contains { $0.headword == card.word.headword })
    }
}
