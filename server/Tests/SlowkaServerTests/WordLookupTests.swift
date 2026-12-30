import Capture
import Hummingbird
import Lexicon
import Testing

@testable import SlowkaServer

@Suite struct WordLookupTests {
    let lookup: WordLookup

    init() throws { lookup = WordLookup(lexicon: try Lexicon(path: TestDictionary.PATH)) }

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
        #expect(WordLookup.LANGUAGES.contains(card.word.language))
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

    @Test func otherEntriesDifferFromTheChosenOne() throws {
        let card = try #require(try lookup.look(up: "借りました").card)
        let other = try #require(card.otherEntries.first)
        #expect(other.meaning != card.word.meaning || other.headword != card.word.headword)
        #expect(lookup.card(of: other).otherEntries.contains { $0.headword == card.word.headword })
    }
}
