import Language
import Testing

struct LanguageDetectorTests {
    private static let DICTIONARY: [String: Set<String>] = [
        "list": ["en", "pl"], "house": ["en"], "watch": ["en", "hu"], "wifi": ["ja"], "CD": ["ja", "en"], "pan": ["es", "pl"],
        "学生": ["ja", "zh"], "图书馆": ["zh"], "šuo": ["lt"],
    ]
    private static let WORDS_OF_SENTENCES: [String: Set<String>] = [
        "en": [
            "she", "works", "for", "in", "as", "a", "reporter", "let's", "film", "of", "words", "is", "the", "free", "this",
            "hotel",
        ],
        "es": ["los", "comen", "con"],
        "pl": ["ten", "czyta"],
    ]
    private func detect(_ word: String, _ sentence: String = "", languages: [String] = ["ja", "en"]) -> String {
        let detector = LanguageDetector(userLanguages: languages) { word in
            (Self.DICTIONARY[word] ?? []).union(Self.WORDS_OF_SENTENCES.filter { $0.value.contains(word) }.keys)
        }
        let guess = detector.detect(word: word, sentence: sentence)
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

    @Test func otherWordsOfSentenceShowLanguage() {
        #expect(detect("pan", "Los niños comen pan con queso.", languages: ["ja", "es", "pl"]) == "es?")
        #expect(detect("pan", "Los comen con pan.", languages: ["ja", "es", "pl"]) == "es")
        #expect(detect("pan", "Ten pan czyta.", languages: ["ja", "es", "pl"]) == "pl")
        #expect(detect("pan", languages: ["en", "es"]) == "es")
    }

    @Test func sentenceWithoutKanaIsChineseWhenChineseWasChosen() {
        #expect(detect("学生", "他是学生。", languages: ["ja", "en", "zh"]) == "zh?")
        #expect(detect("学生", "彼は学生です。", languages: ["ja", "en", "zh"]) == "ja")
        #expect(detect("学生", "他是学生。", languages: ["zh"]) == "zh")
        #expect(detect("图书馆", "我在图书馆。", languages: ["ja", "zh"]) == "zh")
    }

    @Test func onlyLanguageKnowingTheWordIsCertain() {
        #expect(detect("Šuo", "Šuo bėga greitai.", languages: ["en", "lt"]) == "lt")
    }

    @Test func wordFromLanguageThatWasNotChosenIsNotJapanese() {
        #expect(detect("понимаю", "Я ничего не понимаю.") == "en?")
        #expect(detect("猫", languages: ["en"]) == "ja?")
    }

    @Test func unknownLatinWordIsEnglishAndNeedsReview() {
        #expect(detect("blorf") == "en?")
        #expect(detect("blorf", languages: ["ja"]) == "ja?")
        #expect(detect("wifi") == "ja?")
    }
}
