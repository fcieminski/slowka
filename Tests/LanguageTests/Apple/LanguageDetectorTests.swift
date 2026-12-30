import Language
import NaturalLanguage
import Testing
import WordModel

struct LanguageDetectorTests {
    private static let DICTIONARY: [String: Set<String>] = [
        "list": ["en", "pl"], "most": ["en", "pl"], "house": ["en"], "kot": ["pl"], "hand": ["en", "de"], "bestellen": ["de"],
        "pan": ["en", "pl", "es"],
        "wifi": ["ja"], "CD": ["ja", "en"],
    ]
    private func detect(_ word: String, _ sentence: String = "", languages: [String] = ["ja", "en", "pl"]) -> String {
        let guess = LanguageDetector(userLanguages: languages) { Self.DICTIONARY[$0] ?? [] }.detect(
            word: word, sentence: sentence)
        return guess.isCertain ? guess.code : "\(guess.code)?"
    }

    @Test func japaneseAndKoreanAreRecognizedByScript() {
        #expect(detect("たべる") == "ja")
        #expect(detect("図書館") == "ja")
        #expect(detect("사랑") == "ko")
        #expect(detect("学生", "我是学生，他也是学生。", languages: ["zh", "en"]) == "zh")
        #expect(detect("学生", "我是学生，他也是学生。") == "ja?")
    }

    @Test func latinAbbreviationIsJapaneseOnlyInJapaneseSentence() {
        #expect(detect("NHK", "昨日NHKのニュースを見ました。") == "ja")
        #expect(detect("NHK", "She works for NHK in Tokyo as a reporter.") == "en")
        #expect(detect("house", "「house」は家という意味です。") == "en")
    }

    @Test func zeroCharacterInWordIsHarmless() {
        #expect(detect("A\0", "A\0A\0A\0A\0Aは字です。") == "ja")
    }

    @Test func sentenceShowsLanguageEvenOutsideUserLanguages() {
        #expect(detect("bestellen", "Ich möchte bitte einen Kaffee bestellen.") == "de")
        #expect(detect("hand", "Er nahm das Kind an die Hand und ging nach Hause.") == "de")
        #expect(detect("list", "Wczoraj dostałem długi list od babci.") == "pl")
        #expect(detect("house", "Oglądałem wczoraj serial, który nazywa się house.") == "pl?")
    }

    @Test func latinWordKnownOnlyInJapaneseNeedsReview() {
        #expect(detect("wifi") == "ja?")
        #expect(detect("wifi", "Is the wifi free in this hotel?") == "en")
        #expect(detect("CD") == "en")
    }

    @Test func wordAloneIsDecidedByDictionaryThenBySpelling() {
        #expect(detect("House") == "en")
        #expect(detect("kot") == "pl")
        #expect(detect("list") == "en?")
        #expect(detect("most") == "en?")
        #expect(detect("dziewczynkami") == "pl")
    }

    @Test func everyLanguageKnownToSystemHasPolishName() {
        let recognized: [NLLanguage] = [
            .japanese, .simplifiedChinese, .traditionalChinese, .norwegian, .ukrainian, .kazakh, .tibetan, .oriya, .burmese,
        ]
        #expect(recognized.allSatisfy { Languages.ALL.contains(String($0.rawValue.prefix(2))) })
        #expect(Languages.ALL.allSatisfy { Languages.name($0) != $0 })
        #expect(Languages.name("ja") == "japoński")
    }
}
