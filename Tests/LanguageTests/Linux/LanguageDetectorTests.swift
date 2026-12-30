import Language
import Testing

struct LanguageDetectorTests {
    private static let DICTIONARY: [String: Set<String>] = [
        "list": ["en", "pl"], "house": ["en"], "watch": ["en", "hu"], "wifi": ["ja"], "CD": ["ja", "en"],
    ]
    private func detect(_ word: String, _ sentence: String = "") -> String {
        let guess = LanguageDetector(userLanguages: ["ja", "en"]) { Self.DICTIONARY[$0] ?? [] }.detect(
            word: word, sentence: sentence)
        return guess.isCertain ? guess.code : "\(guess.code)?"
    }

    @Test(arguments: [
        ("たべる", "", "ja"), ("図書館", "", "ja"), ("学生", "我是学生，他也是学生。", "ja"), ("NHK", "昨日NHKのニュースを見ました。", "ja"),
        ("NHK", "She works for NHK in Tokyo as a reporter.", "en"), ("house", "「house」は家という意味です。", "en"),
        ("watch", "Let's watch a film.", "en"), ("list", "A list of words.", "en"),
        ("wifi", "Is the wifi free in this hotel?", "en"),
        ("House", "", "en"), ("CD", "", "en"), ("A\0", "A\0A\0A\0A\0Aは字です。", "ja"),
    ])
    func scriptTellsJapaneseFromEnglish(word: String, sentence: String, expected: String) {
        #expect(detect(word, sentence) == expected)
    }

    @Test func unknownLatinWordIsEnglishAndNeedsReview() {
        #expect(detect("blorf") == "en?")
        #expect(detect("wifi") == "ja?")
    }
}
