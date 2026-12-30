import Testing
import WordModel

@testable import Lexicon

struct EnglishSentenceTests {
    private func partOfSpeech(of word: String, in sentence: String) throws -> String? {
        let place = try #require(sentence.range(of: word))
        return EnglishSentence(sentence, wordAt: place)?.partsOfSpeech.first
    }

    @Test(arguments: [
        ("She closed the door quietly.", "quietly", PART_OF_SPEECH.ADVERB), ("Turn left here.", "left", PART_OF_SPEECH.ADVERB),
        ("Once you arrive, call me.", "Once", PART_OF_SPEECH.CONJUNCTION), ("Still, he came.", "Still", PART_OF_SPEECH.ADVERB),
        ("Every room is free.", "Every", PART_OF_SPEECH.DETERMINER), ("Read the book.", "book", PART_OF_SPEECH.NOUN),
        ("A light bag.", "light", PART_OF_SPEECH.ADJECTIVE), ("I can book it.", "book", PART_OF_SPEECH.VERB),
        ("He walked past the shop.", "past", PART_OF_SPEECH.PREPOSITION), ("We’ve watered it.", "watered", PART_OF_SPEECH.VERB),
        ("They have work.", "work", PART_OF_SPEECH.NOUN), ("I have cold hands.", "cold", PART_OF_SPEECH.ADJECTIVE),
        ("She is still here.", "still", PART_OF_SPEECH.ADVERB), ("He is drinking.", "drinking", PART_OF_SPEECH.VERB),
        ("The soup is cold.", "cold", PART_OF_SPEECH.ADJECTIVE), ("A long walk.", "walk", PART_OF_SPEECH.NOUN),
        ("Does Anna work?", "work", PART_OF_SPEECH.VERB), ("Dogs bark loudly.", "bark", PART_OF_SPEECH.VERB),
        ("Look at this.", "Look", PART_OF_SPEECH.VERB), ("Water the plants.", "Water", PART_OF_SPEECH.VERB),
        ("Go by train.", "train", PART_OF_SPEECH.NOUN), ("Come in warm clothes.", "warm", PART_OF_SPEECH.ADJECTIVE),
        ("He runs fast.", "fast", PART_OF_SPEECH.ADVERB), ("She works hard.", "hard", PART_OF_SPEECH.ADVERB),
        ("She works here.", "works", PART_OF_SPEECH.VERB), ("Birds can fly.", "fly", PART_OF_SPEECH.VERB),
        ("The water supply is low.", "supply", PART_OF_SPEECH.NOUN), ("An early train.", "early", PART_OF_SPEECH.ADJECTIVE),
        ("I'm tired.", "tired", PART_OF_SPEECH.ADJECTIVE), ("She was very willing.", "willing", PART_OF_SPEECH.ADJECTIVE),
        ("The film was boring.", "boring", PART_OF_SPEECH.ADJECTIVE), ("It was always raining.", "raining", PART_OF_SPEECH.VERB),
        ("It was closed by the police.", "closed", PART_OF_SPEECH.VERB), ("Is Anna busy?", "busy", PART_OF_SPEECH.ADJECTIVE),
        ("I'm not cold.", "cold", PART_OF_SPEECH.ADJECTIVE), ("She really wanted it.", "wanted", PART_OF_SPEECH.VERB),
        ("It is so cold.", "so", PART_OF_SPEECH.ADVERB), ("I didn't even look.", "even", PART_OF_SPEECH.ADVERB),
        ("He has just left.", "left", PART_OF_SPEECH.VERB), ("Did you sleep well?", "well", PART_OF_SPEECH.ADVERB),
        ("Stay until he comes.", "until", PART_OF_SPEECH.CONJUNCTION),
        ("I know that it works.", "that", PART_OF_SPEECH.CONJUNCTION),
        ("Each of them won.", "Each", PART_OF_SPEECH.PRONOUN), ("We ate after midnight.", "after", PART_OF_SPEECH.PREPOSITION),
        ("After moving house, he left.", "moving", PART_OF_SPEECH.VERB),
        ("Animals sleep at night.", "sleep", PART_OF_SPEECH.VERB),
        ("Is it a red car?", "red", PART_OF_SPEECH.ADJECTIVE),
        ("The bank offered help.", "bank", PART_OF_SPEECH.NOUN), ("I have red shoes.", "red", PART_OF_SPEECH.ADJECTIVE),
        ("The shop is round the corner.", "round", PART_OF_SPEECH.PREPOSITION),
        ("First, wash it.", "First", PART_OF_SPEECH.ADVERB),
        ("I saw it last week.", "last", PART_OF_SPEECH.ADJECTIVE), ("Turn it off.", "off", PART_OF_SPEECH.ADVERB),
        ("Did Anna like the film?", "like", PART_OF_SPEECH.VERB), ("When does the bank close?", "close", PART_OF_SPEECH.VERB),
        ("Is there any milk left?", "left", PART_OF_SPEECH.VERB), ("Work was hard.", "Work", PART_OF_SPEECH.NOUN),
        ("It looks like rain.", "like", PART_OF_SPEECH.PREPOSITION), ("Anna needs help.", "help", PART_OF_SPEECH.NOUN),
        ("My son needs clean socks.", "clean", PART_OF_SPEECH.ADJECTIVE), ("My head hurts.", "head", PART_OF_SPEECH.NOUN),
        ("I'm at work all day.", "work", PART_OF_SPEECH.NOUN), ("You did well.", "well", PART_OF_SPEECH.ADVERB),
        ("My parents like it.", "like", PART_OF_SPEECH.VERB),
    ])
    func neighboursTellPartOfSpeech(sentence: String, word: String, expected: String) throws {
        #expect(try partOfSpeech(of: word, in: sentence) == expected)
    }

    @Test func wordWithoutHintsHasNoPartOfSpeech() throws {
        #expect(try partOfSpeech(of: "Tokyo", in: "Tokyo tower") == nil)
        #expect(EnglishSentence("...", wordAt: "...".startIndex..<"...".endIndex) != nil)
        #expect(EnglishSentence("", wordAt: "".startIndex..<"".endIndex) == nil)
    }
}
