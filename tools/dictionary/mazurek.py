import xml.etree.ElementTree as ElementTree
from multiprocessing import Pool
from typing import NamedTuple

from constants import JAPANESE, LOWEST_PRIORITY, MAZUREK_SOURCE
from mazurek_constants import (
    AFFIXES,
    AUXILIARIES,
    COUNTER,
    FIRST_PRIORITY_OUTSIDE_LESSONS,
    FREQUENCY_MARK,
    LABELS,
    LANGUAGE_ATTRIBUTE,
    LOANWORD_ORIGIN,
    MAIN_MARKS,
    MAX_LABELS,
    MISSING_GLOSS,
    NOT_NUMBER_WORDS,
    NUMBER,
    PARTICLE,
    POLISH_GLOSS,
    SEARCH_ONLY,
    TEXTBOOK_READINGS,
    UNKNOWN_FREQUENCY,
    UNKNOWN_PRIORITY,
    UNSURE_MARK,
    USUALLY_KANA,
    VERB_LABEL,
)
from text import cleaned_gloss, hiragana, unique


class Writing(NamedTuple):
    text: str
    notes: set
    marks: set


class Reading(NamedTuple):
    text: str
    notes: set
    marks: set
    only_for: list
    without_kanji: bool

    def fits(self, writing):
        return not self.notes & SEARCH_ONLY and not self.without_kanji and (not self.only_for or writing in self.only_for)


class Sense(NamedTuple):
    gloss: str
    parts_of_speech: list
    notes: list


class Word(NamedTuple):
    writings: list
    readings: list
    senses: list
    label: str
    parts_of_speech: list
    usually_kana: bool
    is_common: bool
    priority: int
    is_from_counters: bool

    @property
    def main_reading(self):
        return self.readings[0].text

    @property
    def headword(self):
        return self.writings[0].text if self.writings else self.main_reading

    @property
    def is_shown_in_kana(self):
        return self.usually_kana or not self.writings

    @property
    def is_affix(self):
        return self.label.split(", ")[0] in AFFIXES

    @property
    def is_bound(self):
        return self.is_affix or self.label.split(", ")[0] in AUXILIARIES

    @property
    def is_in_lessons(self):
        return self.priority < FIRST_PRIORITY_OUTSIDE_LESSONS

    def is_number_word(self, text):
        main_writing = self.writings[0].text if self.writings else ""
        counted = NUMBER.sub("", main_writing)
        return (
            self.is_in_lessons
            and main_writing[:1].isdigit()
            and counted != ""
            and NUMBER.sub("", text) == counted
            and text not in NOT_NUMBER_WORDS
        )

    def lesson(self):
        if PARTICLE in self.parts_of_speech:
            lesson = 0
        else:
            lesson = min(self.priority, FIRST_PRIORITY_OUTSIDE_LESSONS)
        if self.is_affix and not self.is_shown_in_kana:
            return max(lesson, FIRST_PRIORITY_OUTSIDE_LESSONS - 1)
        if self.is_from_counters and COUNTER in self.parts_of_speech and not self.is_affix:
            return FIRST_PRIORITY_OUTSIDE_LESSONS
        return lesson


def add_mazurek(database, files):
    with Pool() as pool:
        for words in pool.imap(read_words, files):
            for word in words:
                add_word(database, word)


def read_words(path):
    words = []
    for _, element in ElementTree.iterparse(path):
        if element.tag != "entry":
            continue
        senses = [sense for sense in map(read_sense, element.findall("sense")) if sense.gloss]
        if senses:
            words.append(read_word(element, senses))
        element.clear()
    return words


def read_sense(element):
    return Sense(polish_gloss(element), texts(element, "pos"), texts(element, "misc"))


def read_word(element, senses):
    attributes = {attribute.get("type"): attribute.get("value") for attribute in element.iter("attributeList")}
    return Word(
        writings=[read_writing(writing) for writing in element.findall("k_ele")],
        readings=[read_reading(reading) for reading in element.findall("r_ele")],
        senses=[sense.gloss for sense in senses],
        label=polish_label(senses[0].parts_of_speech),
        parts_of_speech=unique(name for sense in senses for name in sense.parts_of_speech),
        usually_kana=USUALLY_KANA in senses[0].notes,
        is_common="COMMON_WORD" in attributes,
        priority=int(attributes.get("PRIORITY", UNKNOWN_PRIORITY)),
        is_from_counters={group.text for group in element.iter("groupsList")} == {"COUNTERS"},
    )


def read_writing(element):
    return Writing(element.findtext("keb"), set(texts(element, "ke_inf")), set(texts(element, "ke_pri")))


def read_reading(element):
    return Reading(
        text=element.findtext("reb"),
        notes=set(texts(element, "re_inf")),
        marks=set(texts(element, "re_pri")),
        only_for=texts(element, "re_restr"),
        without_kanji=element.find("re_nokanji") is not None,
    )


def texts(element, tag):
    return [child.text for child in element.findall(tag)]


def polish_texts(element, tag):
    return [child.text for child in element.findall(tag) if child.get(LANGUAGE_ATTRIBUTE) == POLISH_GLOSS]


def polish_gloss(sense):
    glosses = [gloss.strip(" ,") for gloss in polish_texts(sense, "gloss")]
    glosses = [gloss for gloss in glosses if not MISSING_GLOSS.fullmatch(gloss)]
    if not glosses:
        return ""
    notes = [LOANWORD_ORIGIN.sub("", note) for note in polish_texts(sense, "s_inf")]
    comments = "".join(f" ({note})" for note in notes if note)
    return cleaned_gloss((", ".join(glosses) + comments).replace(UNSURE_MARK, ""))


def polish_label(parts_of_speech):
    labels = [LABELS.get(name) or other_verb_label(name) for name in parts_of_speech]
    return ", ".join(unique(label for label in labels if label)[:MAX_LABELS])


def other_verb_label(name):
    return VERB_LABEL if " verb" in name and "transitive" not in name else ""


def frequency(marks):
    ranks = [int(mark.removeprefix(FREQUENCY_MARK)) for mark in marks if mark.startswith(FREQUENCY_MARK)]
    return min(ranks, default=UNKNOWN_FREQUENCY)


def add_word(database, word):
    entry = database.add_entry(
        JAPANESE,
        word.headword,
        hiragana(word.main_reading) if word.writings else "",
        word.label,
        word.parts_of_speech,
        MAZUREK_SOURCE,
        word.senses,
        priority=LOWEST_PRIORITY if word.is_affix else word.priority,
    )
    for index, writing in enumerate(word.writings):
        add_writing(database, entry, word, writing, is_main=index == 0)
    for index, reading in enumerate(word.readings):
        add_reading(database, entry, word, reading, is_main=index == 0)


def add_writing(database, entry, word, writing, is_main):
    text, notes, marks = writing
    fitting = (reading.text for reading in word.readings if reading.fits(text))
    reading = next(fitting, word.main_reading)
    is_textbook_reading = word.is_in_lessons and TEXTBOOK_READINGS.get(text) == hiragana(reading)
    order = (not is_main, not word.is_common, word.is_affix, not marks & MAIN_MARKS, word.is_shown_in_kana)
    if is_textbook_reading or word.is_number_word(text):
        order = (False,) * len(order)
    order += (word.priority, frequency(marks))
    if notes & SEARCH_ONLY:
        database.add_form(JAPANESE, text, entry, order)
        return
    database.add_form(
        JAPANESE,
        text,
        entry,
        order,
        headword=None if is_main else text,
        reading=hiragana(reading) if reading != word.main_reading else None,
    )


def add_reading(database, entry, word, reading, is_main):
    is_number = word.is_number_word(word.headword)
    order = (
        not (word.is_common or is_number),
        not (reading.marks or is_number),
        word.lesson() if is_main else FIRST_PRIORITY_OUTSIDE_LESSONS,
        not word.is_shown_in_kana,
        word.is_bound,
        word.priority,
        frequency(reading.marks),
    )
    shown = word.main_reading if reading.notes & SEARCH_ONLY else reading.text
    if word.is_shown_in_kana or reading.without_kanji:
        database.add_form(JAPANESE, reading.text, entry, order, headword=shown, reading="")
        return
    database.add_form(
        JAPANESE,
        reading.text,
        entry,
        order,
        headword=reading.only_for[0] if reading.only_for else None,
        reading=hiragana(shown) if shown != word.main_reading else None,
    )
