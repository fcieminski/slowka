from command_line import capture, capture_words, load
from constants import ENGLISH, FIRST_MEANINGS, FROM_DICTIONARY, JAPANESE, MAX_PERCENT, REQUIRED_PERCENT
from measuring import require_percent


def japanese_words():
    texts = load("words.json")[JAPANESE]
    wrong = [text for text, word in zip(texts, capture_words(texts)) if not has_japanese_meaning(word)]
    for (reading, meaning), word in zip(FIRST_MEANINGS.values(), capture_words(list(FIRST_MEANINGS))):
        assert word["reading"] == reading and word["meaning"].startswith(meaning), word
    return require_percent(len(texts), wrong, REQUIRED_PERCENT.ALL)


def has_japanese_meaning(word):
    meaning = word.get("meaning", "")
    return is_from_dictionary(word) and word["language"] == JAPANESE and meaning != "" and "?" not in meaning


def is_from_dictionary(word):
    return word.get("meaningSource") == FROM_DICTIONARY


def english_words():
    common = english_words_with_meaning(load("words.json")[ENGLISH], REQUIRED_PERCENT.ENGLISH_WORDS)
    hard = english_words_with_meaning(load("hard-english.json"), REQUIRED_PERCENT.HARD_ENGLISH_WORDS)
    return f"{common}; {hard}"


def english_words_with_meaning(texts, percent):
    wrong = [text for text, word in zip(texts, capture_words(texts)) if not is_from_dictionary(word)]
    return require_percent(len(texts), wrong, percent)


def japanese_inflection():
    cases = load("japanese-forms.json")
    words = capture_words([form for _, form, *_ in cases])
    wrong = []
    for (base, form, *other_bases), word in zip(cases, words):
        headword = word.get("headword")
        if base not in (headword, word.get("reading")) and headword not in other_bases:
            wrong.append((form, headword, base))
    return require_percent(len(cases), wrong, REQUIRED_PERCENT.JAPANESE_FORMS)


def inflection():
    wrong = []
    total = 0
    for language, cases in load("inflection.json").items():
        forms, bases, sentences = zip(*cases)
        total += len(cases)
        for form, base, word in zip(forms, bases, capture_words(forms, sentences)):
            found = (word.get("headword"), word.get("language"))
            if found != (base, language):
                wrong.append((form, *found))
    return require_percent(total, wrong, REQUIRED_PERCENT.FORMS)


def languages():
    common = [
        {"word": text, "sentence": "", "language": language}
        for language, texts in load("words.json").items()
        for text in texts
    ]
    sample = load("languages.json")
    alone = [{**case, "sentence": ""} for case in sample]
    return "; ".join([
        recognized_languages(common, REQUIRED_PERCENT.LANGUAGES_OF_COMMON_WORDS),
        f"without a sentence {confident_languages(alone, REQUIRED_PERCENT.LANGUAGES_WITHOUT_SENTENCE)}",
        f"with a sentence {confident_languages(sample, REQUIRED_PERCENT.LANGUAGES_WITH_SENTENCE)}",
    ])


def recognized_languages(cases, percent):
    wrong = [error for _, error in language_errors(cases, words_of(cases))]
    return require_percent(len(cases), wrong, percent)


def confident_languages(cases, percent):
    words = words_of(cases)
    errors = language_errors(cases, words)
    certain = [error for word, error in errors if not needs_review(word)]
    to_review = sum(map(needs_review, words))
    assert len(certain) <= len(cases) * MAX_PERCENT.CERTAIN_LANGUAGE_ERRORS / 100, f"errors marked as certain: {certain}"
    assert to_review <= len(cases) * MAX_PERCENT.WORDS_TO_REVIEW / 100, f"too many words to review: {to_review}"
    summary = require_percent(len(cases), [error for _, error in errors], percent)
    return f"{summary}, to review {to_review}, errors marked as certain {len(certain)}"


def words_of(cases):
    return capture_words([case["word"] for case in cases], [case["sentence"] for case in cases])


def language_errors(cases, words):
    return [
        (word, (case["word"], word.get("language")))
        for case, word in zip(cases, words)
        if word.get("language") != case["language"]
    ]


def needs_review(word):
    return word.get("needsReview", True)


def choice():
    sentence = "駅の近くで新しいレストランを見つけました。"
    english_sentence = "She gave up smoking last year."
    texts = [sentence, "時計を", "gave up", "I am looking for a new job."]
    whole, clock, gave_up, looking = capture(texts, ["", "", english_sentence, ""])
    choices = whole["choices"]
    assert {"見つけました", "レストラン"} <= set(choices) and "を" not in choices, whole
    assert clock["word"]["headword"] == "時計", clock
    assert gave_up["word"]["headword"] == "give up", gave_up
    assert gave_up["word"]["sentence"] == english_sentence, gave_up
    assert "job" in looking["choices"], looking
    return " | ".join(choices)


def context():
    cases = load("sentences.json")
    japanese = japanese_homographs(cases[JAPANESE])
    english = english_parts_of_speech(cases[ENGLISH])
    return f"Japanese {japanese}; English, part of speech: {english}"


def japanese_homographs(cases):
    forms, sentences, headwords, readings = zip(*cases)
    words = capture_words(forms, sentences)
    wrong = [
        (form, sentence, word.get("headword"))
        for form, sentence, headword, reading, word in zip(forms, sentences, headwords, readings, words)
        if (word.get("headword"), word.get("reading", "")) != (headword, reading)
    ]
    return require_percent(len(cases), wrong, REQUIRED_PERCENT.JAPANESE_HOMOGRAPHS)


def english_parts_of_speech(cases):
    forms, sentences, accepted = zip(*cases)
    words = capture_words(forms, sentences)
    wrong = [
        (form, sentence, word.get("partOfSpeech"))
        for form, sentence, parts, word in zip(forms, sentences, accepted, words)
        if word.get("partOfSpeech") not in parts
    ]
    return require_percent(len(cases), wrong, REQUIRED_PERCENT.ENGLISH_PARTS_OF_SPEECH)
