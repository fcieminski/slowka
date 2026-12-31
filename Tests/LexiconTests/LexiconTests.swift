import Foundation
import TestSupport
import Testing
import WordModel

@testable import Lexicon

@Suite(.enabled(if: TestDictionaries.IS_BUILT, "\(TestDictionaries.HOW_TO_BUILD)"))
struct LexiconTests {
    private let lexicon: Lexicon

    init() throws { lexicon = try TestDictionaries.LEXICON.get() }

    private func languages(containing form: String) -> Set<String> {
        lexicon.languages(containing: form, among: ["ja", "en", "pl", "de"])
    }

    @Test(arguments: [
        ("秋", "秋", "あき", "jesień"), ("頭", "頭", "あたま", "głowa"), ("辛い", "辛い", "からい", "ostry"),
        ("今日", "今日", "きょう", "dziś"), ("人", "人", "ひと", "osoba"), ("みる", "見る", "みる", "patrzeć"),
        ("こと", "こと", "", "rzecz"), ("パン", "パン", "", "chleb"),
        ("彼", "彼", "かれ", "on"), ("米", "米", "こめ", "ryż"), ("先", "先", "さき", "koniuszek"),
        ("おじ", "叔父", "おじ", "wuj"), ("つき", "月", "つき", "księżyc"), ("はし", "橋", "はし", "most"),
        ("四月", "四月", "しがつ", "kwiecień"), ("五月", "五月", "ごがつ", "maj"), ("三十日", "三十日", "さんじゅうにち", "30"),
        ("二時", "二時", "にじ", "druga godzina"),
        ("四時", "四時", "よじ", "czwarta godzina"), ("五分", "五分", "ごふん", "pięć minut"), ("二十歳", "二十歳", "はたち", "dwadzieścia lat"),
        ("ごじ", "５時", "ごじ", "piąta godzina"),
        ("眼", "眼", "め", "oko"), ("街", "街", "まち", "miasto"), ("御飯", "御飯", "ごはん", "ryż"), ("空ける", "空ける", "あける", "otwierać"),
        ("一寸", "一寸", "ちょっと", "trochę"),
        ("十分", "十分", "じゅうぶん", "wystarczająco"), ("一日", "一日", "いちにち", "jeden dzień"), ("二三日", "二三日", "にさんにち", "dwa lub trzy dni"),
        ("二十", "二十", "にじゅう", "dwadzieścia"),
    ])
    func commonJapaneseWordComesFirst(form: String, headword: String, reading: String, meaning: String) throws {
        let best = try #require(lexicon.entries(for: form, language: "ja").first)
        #expect(best.headword == headword)
        #expect(best.reading == reading)
        #expect(best.senses[0].contains(meaning))
    }

    @Test(arguments: [
        ("en", "went", "go"), ("en", "children", "child"), ("en", "houses", "house"), ("en", "stopped", "stop"),
        ("en", "running", "run"), ("en", "gave up", "give up"), ("en", "bigger", "big"), ("en", "studies", "study"),
        ("en", "better", "good"), ("en", "dog's", "dog"), ("en", "TVs", "TV"), ("en", "made up my mind", "make up one's mind"),
        ("pl", "niej", "ona"), ("pl", "częściej", "często"), ("pl", "np", "np."), ("pl", "dzieci", "dziecko"),
        ("pl", "zjadłem", "zjeść"), ("pl", "poszła", "pójść"), ("pl", "mojego", "mój"), ("pl", "zapalał się", "zapalać"),
        ("de", "Häuser", "Haus"), ("de", "ging", "gehen"),
    ])
    func inflectedFormLeadsToItsHeadword(language: String, form: String, headword: String) {
        #expect(lexicon.entries(for: form, language: language).contains { $0.headword == headword })
        #expect(lexicon.contains(form, language: language))
        #expect(languages(containing: form).contains(language))
    }

    @Test(arguments: [("sv", "modern", "nowoczesny"), ("it", "uso", "użycie"), ("nl", "open", "otwarty"), ("tr", "dal", "gałąź")])
    func headwordComesBeforeInflectedFormOfOtherWord(language: String, form: String, meaning: String) throws {
        let best = try #require(lexicon.entries(for: form, language: language).first)
        #expect(best.headword == form)
        #expect(best.senses.joined().contains(meaning))
    }

    @Test func verbFormsAreNotGivenToNounWithTheSameSpelling() {
        #expect(!lexicon.entries(for: "schopt", language: "nl").contains { $0.partOfSpeech == "rzeczownik" })
    }

    @Test(arguments: [("İyi", "iyi"), ("İnsan", "insan"), ("İstanbul", "İstanbul"), ("Isı", "ısı"), ("Işığı", "ışık")])
    func turkishCapitalWithDotIsRecognized(form: String, headword: String) {
        #expect(lexicon.entries(for: form, language: "tr").first?.headword == headword)
    }

    @Test(arguments: [
        ("hermanas", "hermana"), ("chicos", "chico"), ("hijas", "hija"), ("yeguas", "yegua"), ("graves", "grave"),
        ("impacientes", "impaciente"), ("puedo", "poder"),
    ])
    func spanishFormLeadsToItsHeadword(form: String, headword: String) {
        #expect(lexicon.entries(for: form, language: "es").first?.headword == headword)
    }

    @Test(arguments: [
        ("rates", "rate"), ("pennies", "penny"), ("stages", "stage"), ("taped", "tape"), ("fines", "fine"), ("bees", "bee"),
        ("boxes", "box"), ("tapped", "tap"), ("biggest", "big"), ("quizzes", "quiz"), ("goes", "go"),
    ])
    func spellingTellsHeadwordOfEnglishForm(form: String, headword: String) {
        #expect(lexicon.entries(for: form, language: "en").first?.headword == headword)
    }

    @Test(arguments: [
        ("good", "good", "dobry"), ("man", "man", "mężczyzna"), ("now", "now", "teraz"), ("night", "night", "noc"),
        ("in", "in", "w "), ("just", "just", "tylko"), ("up", "up", "do góry"), ("his", "his", "jego"),
        ("came", "come", "przyjść"), ("broken", "break", "rozbijać"), ("flew", "fly", "latać"), ("saw", "see", "widzieć"),
        ("people", "people", "ludzie"), ("goods", "goods", "towary"), ("minutes", "minute", "minuta"), ("it's", "it's", "it is"),
    ])
    func commonMeaningComesFirstWithoutSentence(form: String, headword: String, meaning: String) throws {
        let best = try #require(lexicon.entries(for: form, language: "en").first)
        #expect(best.headword == headword)
        #expect(best.senses[0].contains(meaning))
    }

    @Test func spanishNounIsNotTakenForVerb() {
        #expect(lexicon.entries(for: "nada", language: "es").first?.headword == "nada")
        #expect(lexicon.entries(for: "trabajo", language: "es").first?.headword == "trabajo")
    }

    @Test func reflexivePronounIsNotFormOfVerbs() {
        #expect(lexicon.entries(for: "się", language: "pl").map(\.headword) == ["się"])
    }

    @Test func meaningGivenAfterArrowIsKept() throws {
        #expect(try #require(lexicon.entries(for: "Note", language: "de").first).senses.contains { $0.contains("ocena") })
    }

    @Test func namesAndAbbreviationsCountOnlyInTheirOwnCase() {
        for word in ["who", "new", "now", "her", "got"] {
            #expect(!languages(containing: word).contains("pl"))
        }
        for word in ["nas", "tobie", "herbie", "po"] {
            #expect(!languages(containing: word).contains("en"))
        }
        #expect(languages(containing: "monday") == ["en"])
        #expect(languages(containing: "WHO").isSuperset(of: ["en", "pl"]))
    }

    @Test func everydaySentenceUsuallyTellsPartOfSpeech() {
        let wrong = CASES.EVERYDAY_SENTENCES.filter { example in
            let found = lexicon.entries(for: example.word, language: "en", sentence: example.sentence)
            return found.first?.partOfSpeech != example.partOfSpeech
        }
        let right = CASES.EVERYDAY_SENTENCES.count - wrong.count
        #expect(right * 100 >= CASES.EVERYDAY_SENTENCES.count * CASES.MIN_PERCENT_OF_RIGHT_PARTS, "\(wrong.map(\.sentence))")
    }

    @Test(arguments: [("I saw a saw.", "saw", ["see", "saw"]), ("I left my bag on the left.", "left", ["leave", "left"])])
    func placeOfWordTellsWhichOccurrenceIsMeant(sentence: String, word: String, headwords: [String]) {
        let found = sentence.ranges(of: word).map { place in
            lexicon.entries(for: word, language: "en", sentence: sentence, wordStart: place.lowerBound).first?.headword
        }
        #expect(found == headwords)
    }

    @Test func capitalLetterInsideSentenceMeansName() {
        #expect(lexicon.entries(for: "Turkey", language: "en", sentence: "He lives in Turkey now.").first?.senses == ["Turcja"])
        #expect(lexicon.entries(for: "turkey", language: "en", sentence: "We ate turkey.").first?.senses.first == "indyk")
    }

    @Test func headwordFollowsSelectedSpelling() {
        #expect(lexicon.entries(for: "持主", language: "ja").first?.headword == "持ち主")
        #expect(lexicon.entries(for: "林檎", language: "ja").first?.headword == "林檎")
        #expect(lexicon.entries(for: "りんご", language: "ja").first?.headword == "りんご")
    }

    @Test func usualReadingIsToldFromRareOne() {
        #expect(lexicon.isUsualReading("からい", of: "辛い"))
        #expect(!lexicon.isUsualReading("つらい", of: "辛い"))
        #expect(lexicon.isUsualReading("", of: "こと"))
    }

    @Test func japanesePartsOfSpeechKeepNamesFromDictionary() {
        #expect(lexicon.japaneseHeadwords(of: "書く").contains { $0.partsOfSpeech.contains("Godan verb with 'ku' ending") })
        #expect(lexicon.japaneseHeadwords(of: "かく").contains { $0.partsOfSpeech.contains("Godan verb with 'ku' ending") })
        #expect(lexicon.japaneseHeadwords(of: "書いた").isEmpty)
    }

    @Test func unknownWordHasNoEntries() {
        #expect(lexicon.entries(for: "xqzwv", language: "en").isEmpty)
        #expect(!lexicon.contains("xqzwv", language: "en"))
        #expect(languages(containing: "xqzwv").isEmpty)
    }

    @Test func sourcesHaveLicenses() {
        let names = Set(lexicon.sources.map(\.name))
        #expect(names == ["Słownik japońsko-polski", "Polski Wikisłownik", "Odmiana słów UniMorph", "WikDict"])
        #expect(lexicon.sources.allSatisfy { $0.license.contains("CC BY") && $0.url.hasPrefix("https://") })
    }
}

struct LexiconFileTests {
    private let folder = TemporaryFolder()

    private func file(_ statements: String) throws -> URL {
        let file = folder.url.appending(path: "en.sqlite")
        try Database(path: file.path).execute(statements)
        return file
    }

    @Test(arguments: ["PRAGMA user_version = 2", "PRAGMA user_version = 3", "CREATE TABLE entry (id INTEGER)"])
    func dictionaryFromAnotherVersionIsRefused(statements: String) throws {
        let file = try file(statements)
        #expect(!Lexicon.canRead(file))
        let error = #expect(throws: LexiconFileError.self) { try Lexicon(folder: folder.url) }
        #expect(error?.localizedDescription.contains(file.lastPathComponent) == true)
        #expect(error?.localizedDescription.contains("./build.sh") == true)
    }

    @Test func fileThatIsNotDictionaryIsRefused() throws {
        let file = folder.url.appending(path: "en.sqlite")
        try Data(String(repeating: "To nie jest słownik. ", count: 100).utf8).write(to: file)
        #expect(!Lexicon.canRead(file))
        #expect(throws: LexiconFileError.self) { try Lexicon(files: [file]) }
    }

    @Test func folderWithoutDictionariesIsRefused() {
        #expect(throws: LexiconFileError.self) { try Lexicon(folder: folder.url) }
    }
}
