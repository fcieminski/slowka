import Language
import NaturalLanguage
import Testing
import WordModel

struct LanguageDetectorTests {
    private static let DICTIONARY: [String: Set<String>] = [
        "list": ["en", "pl"], "most": ["en", "pl"], "house": ["en"], "kot": ["pl"], "hand": ["en", "de"], "bestellen": ["de"],
        "madrugada": ["es", "pt"], "canis": ["la"], "dominum": ["la"], "amat": ["la"], "wifi": ["ja"], "CD": ["ja", "en"],
        "llyfr": ["cy"], "newydd": ["cy"], "grazas": ["gl"], "por": ["es"], "la": ["es"], "ayuda": ["es"], "šuo": ["lt"],
        "i": ["en", "pl", "nb", "nn"], "gotta": ["en"], "go": ["en"], "eg": ["nn"], "ikkje": ["nn"], "heim": ["nn"],
        "in": ["en", "la"], "puer": ["la"], "horto": ["la"], "ludit": ["la"],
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

    @Test func onlyChosenLanguagesAreConsidered() {
        #expect(detect("bestellen", "Ich möchte bitte einen Kaffee bestellen.", languages: ["en", "de"]) == "de")
        #expect(detect("bestellen", "Ich möchte bitte einen Kaffee bestellen.").hasSuffix("?"))
        #expect(detect("madrugada", languages: ["en", "es", "pl"]) == "es")
        #expect(detect("madrugada", languages: ["en", "pl", "pt"]) == "pt")
    }

    @Test func languageUnknownToSystemIsRecognizedByItsDictionary() {
        #expect(detect("canis", "Canis dominum amat.", languages: ["en", "la", "pl"]) == "la")
        #expect(detect("llyfr", "Mae llyfr newydd ar y bwrdd.", languages: ["ja", "en", "pl", "cy"]) == "cy")
        #expect(detect("grazas", "Moitas grazas por la ayuda.", languages: ["es", "gl"]) == "gl?")
        #expect(detect("Šuo", "Šuo bėga greitai.", languages: ["lt"]) == "lt")
    }

    @Test(arguments: [
        ("merci", "Merci beaucoup!"), ("obrigado", "Muito obrigado!"), ("teşekkür", "Çok teşekkür ederim."),
        ("привет", "Привет, мир!"), ("понимаю", "Я ничего не понимаю."),
    ]) func wordFromLanguageThatWasNotChosenIsNotJapanese(_ word: String, _ sentence: String) {
        #expect(["en?", "pl?"].contains(detect(word, sentence)))
    }

    @Test func kanjiIsNeverEnglish() {
        #expect(["ja?", "zh?"].contains(detect("猫", languages: ["en", "pl"])))
    }

    @Test func sentenceShowsWhichChosenLanguageIsMeant() {
        #expect(detect("hand", "Er nahm das Kind an die Hand und ging nach Hause.", languages: ["en", "de"]) == "de")
        #expect(detect("list", "Wczoraj dostałem długi list od babci.") == "pl")
        #expect(detect("house", "Oglądałem wczoraj serial, który nazywa się house.") == "pl?")
    }

    @Test func restOfSentenceDecidesWhenSystemIsNotSure() {
        #expect(detect("I", "I gotta go.") == "en?")
        #expect(detect("i", "Eg kjem ikkje heim i dag.", languages: ["nb", "nn"]).hasPrefix("nn"))
        #expect(detect("in", "Puer in horto ludit.", languages: ["ja", "en", "pl", "la"]).hasPrefix("la"))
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
        #expect(detect("blorf", languages: ["ja", "en"]) == "en?")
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
