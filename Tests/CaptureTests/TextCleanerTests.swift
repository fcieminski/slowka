import Testing

@testable import Capture

struct TextCleanerTests {
    @Test(arguments: [
        ("  house, ", "house"), ("„dom”", "dom"), ("時計。", "時計"), ("「猫」", "猫"), ("コーヒー", "コーヒー"), ("don't", "don't"),
        ("biblio\u{00AD}teka", "biblioteka"), ("imple‐\nmentation", "implementation"),
        ("imple\u{AD}\nmentation", "implementation"),
        ("هستی\u{200C}شناسی", "هستی\u{200C}شناسی"),
        ("Donau-\nDampfschiff", "Donau-Dampfschiff"), ("⽇本⼈", "日本人"), ("⻑い", "長い"), ("⿊い", "黒い"), ("Kraków[3]", "Kraków"),
        ("of course 🙂", "of course"), ("👍🏽 give up❤️", "give up"), ("🙂", ""), ("give up ☺\u{FE0E} 👨‍👩‍👧", "give up"),
        ("മീന്\u{200D}", "മീന്\u{200D}"),
        ("give\nup", "give up"), ("図書\n館", "図書館"), ("\0do\0m\0", "dom"), ("e\u{301}t\u{E9}", "été"),
    ])
    func wordLosesPunctuationAndInvisibleCharacters(raw: String, expected: String) { #expect(TextCleaner.word(raw) == expected) }

    @Test(arguments: [
        ("2） 薬局は5時に閉まります。", "薬局は5時に閉まります。"), ("1．例です。", "例です。"), ("a) A cat.", "A cat."), ("3. The cat sat.", "The cat sat."),
        ("• Kot.", "Kot."),
        ("3. edycja konkursu", "3. edycja konkursu"), ("3.5 kg mąki", "3.5 kg mąki"), ("（笑）いいね", "（笑）いいね"), ("A cat.", "A cat."),
    ])
    func onlyRealListMarkIsRemoved(raw: String, expected: String) { #expect(TextCleaner.withoutListMark(raw) == expected) }

    @Test func sentenceKeepsItsPunctuation() { #expect(TextCleaner.sentence(" Gdzie jest\n  dom? ") == "Gdzie jest dom?") }

    @Test(arguments: [
        ("The Japanese word 猫 means\nthe animal cat.", "The Japanese word 猫 means the animal cat."),
        ("Słowo 食べる oznacza\njeść coś.", "Słowo 食べる oznacza jeść coś."),
        ("「行くの？」\n「行くよ。」", "「行くの？」「行くよ。」"), ("Wrócił do dom -\nto wszystko.", "Wrócił do dom - to wszystko."),
        ("Ma 3-\nletnie dziecko.", "Ma 3-letnie dziecko."), ("新しい図書\n館です。", "新しい図書館です。"),
    ])
    func everyLineBreakIsJoinedByItsOwnNeighbours(raw: String, expected: String) {
        #expect(TextCleaner.sentence(raw) == expected)
    }
}
