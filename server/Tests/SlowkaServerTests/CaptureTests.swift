import Foundation
import HTTPTypes
import HummingbirdTesting
import Testing
import WordModel

@testable import SlowkaServer

@Suite struct CaptureTests {
    struct Selected: Encodable {
        var text: String
        var context = ""
        var offset = 0
        var origin = "chrome"
    }
    struct Place: Encodable {
        let text: String
        let start: Int
        let length: Int
        var origin: String?
    }
    struct Reply: Decodable {
        struct Saved: Decodable {
            let card: ServerApplicationTests.Card
            let isNew: Bool
            let gainedSentence: Bool
        }
        let saved: Saved?
        let choice: ServerApplicationTests.Choice?
    }

    static let JAPANESE = "昨日は雨だった。図書館で本を二冊借りました。明日返します。"

    let folder = TestFolder()
    let server: ServerApplication

    init() throws { server = try .forTests(in: folder) }

    private func test(_ work: @escaping @Sendable (TestBrowser) async throws -> Void) async throws {
        let token = try await server.token(of: TEST_ACCOUNT.EMAIL)
        try await server.application().test(.router) { try await work(TestBrowser(client: $0).with(token: token)) }
    }

    private static func offset(of text: String, in context: String) throws -> Int {
        try #require(context.range(of: text)).lowerBound.utf16Offset(in: context)
    }

    @Test(arguments: [
        ("借りました", JAPANESE, "ja", "借りる", "図書館で本を二冊借りました。"),
        ("借り", JAPANESE, "ja", "借りる", "図書館で本を二冊借りました。"),
        (
            "borrowed", "It rained. She borrowed two books, and\nI was not there. Later", "en", "borrow",
            "She borrowed two books, and I was not there."
        ),
        ("rynek", "Wczoraj poszliśmy na rynek z dziadkami.", "pl", "rynek", "Wczoraj poszliśmy na rynek z dziadkami."),
    ]) func selectedWordIsSavedWithItsSentence(
        _ text: String, _ context: String, _ language: String, _ headword: String, _ sentence: String
    ) async throws {
        try await test { browser in
            let selected = Selected(text: text, context: context, offset: try Self.offset(of: text, in: context))
            let saved = try #require(try await browser.send(.post, "/api/capture", selected).json(Reply.self).saved)
            #expect(saved.isNew)
            #expect(saved.card.word.language == language)
            #expect(saved.card.word.headword == headword)
            #expect(saved.card.word.sentence == sentence)
            #expect(saved.card.word.origin == "chrome")
            #expect(!saved.card.word.meaning.isEmpty)
            #expect(try await browser.send(.get, "/api/words").json([Word].self) == [saved.card.word])
        }
    }

    @Test func offsetShowsWhichOfSameWordsIsMeant() async throws {
        try await test { browser in
            let context = "The bank was closed. We sat on the bank of the river."
            let second = try #require(context.range(of: "bank", options: .backwards)).lowerBound.utf16Offset(in: context)
            let selected = Selected(text: "bank", context: context, offset: second)
            let saved = try #require(try await browser.send(.post, "/api/capture", selected).json(Reply.self).saved)
            #expect(saved.card.word.sentence == "We sat on the bank of the river.")
        }
    }

    @Test func wordWithoutContextIsSavedAlone() async throws {
        try await test { browser in
            let saved = try #require(
                try await browser.send(.post, "/api/capture", Selected(text: " 図書館 ")).json(Reply.self).saved)
            #expect(saved.card.word.headword == "図書館")
            #expect(saved.card.word.sentence.isEmpty)
        }
    }

    @Test func sameWordGainsMissingSentenceOnce() async throws {
        try await test { browser in
            let context = "She borrowed two books."
            let selections =
                [Selected(text: "borrowed")] + Array(repeating: Selected(text: "borrowed", context: context, offset: 4), count: 2)
            var results: [Reply.Saved] = []
            for selected in selections {
                results.append(try #require(try await browser.send(.post, "/api/capture", selected).json(Reply.self).saved))
            }
            #expect(results.map(\.isNew) == [true, false, false])
            #expect(results.map(\.gainedSentence) == [false, true, false])
            #expect(Set(results.map(\.card.word.id)).count == 1)
        }
    }

    @Test func wordClickedInSelectedSentenceIsSaved() async throws {
        try await test { browser in
            let selected = Selected(text: "図書館で本を二冊借りました。", context: Self.JAPANESE, offset: 8)
            let reply: Reply = try await browser.send(.post, "/api/capture", selected).json()
            #expect(reply.saved == nil)
            #expect(try await browser.send(.get, "/api/words").json([Word].self).isEmpty)
            let choice = try #require(reply.choice)
            let piece = try #require(choice.pieces.first { $0.text == "借りました" })
            let place = Place(text: choice.text, start: piece.start, length: piece.length, origin: "WINWORD")
            let saved = try #require(try await browser.send(.post, "/api/capture/word", place).json(Reply.self).saved)
            #expect(saved.card.word.headword == "借りる")
            #expect(saved.card.word.origin == "WINWORD")
            #expect(saved.card.word.sentence == "図書館で本を二冊借りました。")
        }
    }

    @Test(arguments: [
        Selected(text: "。、 ！"),
        Selected(text: String(repeating: "a b ", count: 200)),
        Selected(text: String(repeating: "x", count: 500)),
        Selected(text: "book", context: String(repeating: "book ", count: 500)),
        Selected(text: "book", origin: String(repeating: "x", count: 500)),
    ]) func wrongSelectionIsRefusedAndNothingIsSaved(_ selected: Selected) async throws {
        try await test { browser in
            let reply = try await browser.send(.post, "/api/capture", selected)
            #expect(reply.status == .unprocessableContent)
            #expect(try await browser.send(.get, "/api/words").json([Word].self).isEmpty)
        }
    }

    @Test(.timeLimit(.minutes(1)), arguments: [Int.min, -1, 1_000_000, Int.max]) func strangeOffsetIsHarmless(_ offset: Int)
        async throws
    {
        try await test { browser in
            let selected = Selected(text: "borrowed\0", context: "She borrowed\0 two books and borrowed\0 a pen.", offset: offset)
            let saved = try #require(try await browser.send(.post, "/api/capture", selected).json(Reply.self).saved)
            #expect(saved.card.word.sentence == "She borrowed two books and borrowed a pen.")
        }
    }
}
