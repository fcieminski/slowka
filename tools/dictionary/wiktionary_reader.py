import gzip
import json
from collections import defaultdict
from typing import NamedTuple

from text import cleaned_gloss
from wiktionary_constants import (
    ADJECTIVE_ENDINGS,
    COMPARISON,
    DESCRIPTIVE_TAGS,
    FORM_NOTE,
    FORM_SEPARATOR,
    FORM_TAGS,
    GRAMMAR_WORDS,
    INFLECTION_TAGS,
    LABELS,
    LETTERS,
    ORIGIN,
    ORIGIN_LABELS,
    PARENTHESES,
    PARENTHESES_OR_ACCENT,
    PARTICIPLE_TAG,
    PROVERB,
    REFERENCE_PATTERNS,
    REFLEXIVE_PRONOUN,
    TARGET_SEPARATOR,
    UNLIKELY_FORM_TAGS,
    VARIANT,
)


class Reference(NamedTuple):
    targets: list
    meaning: str


class Translation(NamedTuple):
    word: str
    label: str
    language_count: int


class WiktionaryWord:
    def __init__(self):
        self.senses = []
        self.is_entry = False
        self.references = []
        self.variant_of = []
        self.comparison_of = []
        self.forms = []
        self.derived_forms = []
        self.inflection = ""
        self.language_count = 0

    def add_sense(self, sense):
        self.senses.append(sense)
        self.is_entry = True

    def add_gloss(self, gloss, tags):
        if ORIGIN.match(gloss) and not tags & FORM_TAGS:
            origin = next((f"{label} " for tag, label in ORIGIN_LABELS.items() if tag in tags), "")
            self.add_sense(origin + cleaned_gloss(gloss))
            return
        reference = find_reference(gloss)
        if reference:
            self.add_reference(reference, is_variant=bool(VARIANT.match(gloss)))
            return
        comparison = COMPARISON.search(gloss)
        if comparison:
            self.comparison_of.append(comparison["target"])
        sense = cleaned_gloss(gloss)
        if any(character.isalnum() for character in sense):
            self.add_sense(sense)

    def add_reference(self, reference, is_variant):
        self.references.append(reference)
        if is_variant:
            self.variant_of += reference.targets
        if reference.meaning:
            self.senses.append(reference.meaning)

    def add_forms(self, texts, tags):
        self.forms += texts
        if PARTICIPLE_TAG in tags:
            stems = [text[:-1] for text in texts if text[-1] in "yi"]
            self.derived_forms += [stem + ending for stem in stems for ending in ADJECTIVE_ENDINGS]


class Wiktionary:
    def __init__(self, path):
        self.words = defaultdict(WiktionaryWord)
        self.redirects = []
        self.translations = defaultdict(list)
        with gzip.open(path, "rt", encoding="utf-8") as lines:
            for line in lines:
                self.add_item(json.loads(line))

    def add_item(self, item):
        if "redirect" in item:
            self.redirects.append((item["title"], item["redirect"]))
        elif len(item["lang_code"]) == 2:
            self.add_word(item)

    def add_word(self, item):
        headword = item["word"]
        label = polish_label(item.get("pos_title") or "")
        word = self.words[(item["lang_code"], headword, label)]
        tags = set(item.get("tags", []))
        for sense in item["senses"]:
            for gloss in sense.get("glosses", []):
                word.add_gloss(gloss, tags.union(sense.get("tags", [])))
        for form in item.get("forms", []):
            form_tags = set(form.get("tags", []))
            word.add_forms(inflected_forms(form["form"], form_tags, headword), form_tags)
        word.inflection = word.inflection or next((tag for tag in INFLECTION_TAGS if tag in tags), "")
        word.language_count += self.add_translations(item.get("translations", []), headword, label)

    def add_translations(self, translations, headword, label):
        foreign_words = {(item["lang_code"], item["word"]) for item in translations if "word" in item}
        language_count = len({language for language, _ in foreign_words})
        for foreign_word in foreign_words:
            self.translations[foreign_word].append(Translation(headword, label, language_count))
        return language_count


def polish_label(title):
    return PROVERB if title.startswith(PROVERB) else LABELS.get(title, title)


def find_reference(gloss):
    matches = (pattern.match(gloss) for pattern in REFERENCE_PATTERNS)
    match = next((match for match in matches if match), None)
    if not match:
        return None
    found = match.groupdict()
    description = PARENTHESES.sub(" ", found.get("description") or "").lower()
    if not GRAMMAR_WORDS.issuperset(LETTERS.findall(description)):
        return None
    targets = [text.strip(" .:!?") for text in TARGET_SEPARATOR.split(PARENTHESES_OR_ACCENT.sub("", found["target"]))]
    targets = [target for target in targets if target]
    return Reference(targets, cleaned_gloss(found.get("meaning") or "")) if targets else None


def inflected_forms(text, tags, headword):
    if not tags or tags & DESCRIPTIVE_TAGS or any(unlikely <= tags for unlikely in UNLIKELY_FORM_TAGS):
        return []
    forms = [FORM_NOTE.sub("", form).strip() for form in FORM_SEPARATOR.split(text)]
    return [form for form in forms if is_real_form(form, headword)]


def is_real_form(form, headword):
    return (
        any(character.isalpha() for character in form)
        and form not in (headword, REFLEXIVE_PRONOUN)
        and len(form.split()) <= len(headword.split())
    )
