from collections import defaultdict

from constants import ENGLISH, JAPANESE, POLISH, WIKTIONARY_SOURCE
from polish_forms import complete_polish_forms
from text import hiragana, normalized, unique
from wiktionary_constants import (
    AFTER_MAZUREK,
    DERIVED_FORM,
    FORM,
    HEADWORD,
    JAPANESE_READING,
    OTHER_RANK_WEIGHTS,
    PRONOUN_PLACEHOLDERS,
    RANK_WEIGHTS,
    REFLEXIVE_ENDING,
    SYLLABLE_SEPARATOR,
    WORD,
)
from wiktionary_reader import Wiktionary


def add_wiktionary(database, path):
    WiktionaryImport(database, Wiktionary(path)).run()


class WiktionaryImport:
    def __init__(self, database, wiktionary):
        self.database = database
        self.words = wiktionary.words
        self.redirects = wiktionary.redirects
        self.translations = wiktionary.translations
        self.japanese_from_mazurek = {text for text, _ in database.forms}
        self.entries = defaultdict(dict)
        self.entry_labels = {}
        self.entry_popularity = {}
        self.labels = defaultdict(list)
        for language, headword, label in self.words:
            self.labels[(language, headword)].append(label)

    def run(self):
        self.add_entries()
        complete_polish_forms(self.words)
        self.add_variants()
        self.add_forms()
        self.add_redirects()

    def add_entries(self):
        for key, word in self.words.items():
            if word.is_entry:
                self.add_entry(key, word.senses)

    def add_variants(self):
        originals = {
            (language, headword, label): self.resolve(language, word.variant_of[0], label)
            for (language, headword, label), word in self.words.items()
            if word.variant_of and not word.is_entry
        }
        for key, entries in originals.items():
            if entries:
                self.add_entry(key, self.database.entry(entries[0]).senses.split("\n"))

    def add_forms(self):
        for key, word in self.words.items():
            language, headword, label = key
            linked = self.link_references(key, word)
            for target in word.comparison_of:
                for entry in self.resolve(language, target, label):
                    self.add_form(headword, entry, FORM)
            own = self.entries[(language, headword)].get(label)
            if not own and not linked and word.senses:
                self.add_entry(key, word.senses)
            for entry in [own] if own else unique(linked):
                self.add_inflection(word, entry)

    def add_redirects(self):
        languages = defaultdict(list)
        for language, headword in self.entries:
            languages[headword].append(language)
        for title, target in self.redirects:
            for language in languages[target]:
                for entry in self.entries[(language, target)].values():
                    self.add_form(title, entry, FORM)

    def add_entry(self, key, senses):
        language, headword, label = key
        reading = ""
        if language == JAPANESE:
            if normalized(headword) in self.japanese_from_mazurek:
                return
            reading, senses = split_japanese_reading(senses)
        entry = self.database.add_entry(language, headword, reading, label, [], WIKTIONARY_SOURCE, unique(senses))
        self.entries[(language, headword)][label] = entry
        self.entry_labels[entry] = label
        self.entry_popularity[entry] = self.popularity(key, senses)
        self.add_form(headword, entry, HEADWORD, inflected=False)
        for text in other_spellings(language, headword, reading):
            self.add_form(text, entry, FORM, inflected=False)

    def add_form(self, text, entry, kind, inflected=True):
        language = self.database.entry(entry).language
        self.database.add_form(language, text, entry, self.order(language, entry, kind), inflected=inflected)

    def order(self, language, entry, kind):
        if language == JAPANESE:
            return AFTER_MAZUREK
        return -round(RANK_WEIGHTS.get(language, OTHER_RANK_WEIGHTS)[kind] * self.entry_popularity[entry])

    def popularity(self, key, senses):
        language, headword, label = key
        meaning = f" {' '.join(WORD.findall(' '.join(senses).lower()))} "
        language_counts = [
            translation.language_count
            * ((f" {translation.word.lower()} " in meaning) + (translation.label == label))
            for translation in self.translations.get((language, headword), [])
        ]
        language_count = max([self.words[key].language_count, *language_counts])
        most_senses = max(len(self.words[(language, headword, other)].senses) for other in self.labels[(language, headword)])
        return (language_count + 1) * len(senses) / max(len(senses), most_senses)

    def resolve(self, language, headword, label, seen=frozenset()):
        if (language, headword) in seen:
            return []
        found = self.entries.get((language, headword), {})
        if label in found:
            return [found[label]]
        if found:
            return list(found.values())
        seen = seen | {(language, headword)}
        return [
            entry
            for other in self.labels.get((language, headword), [])
            for reference in self.words[(language, headword, other)].references
            for target in reference.targets
            for entry in self.resolve(language, target, other, seen)
        ]

    def link_references(self, key, word):
        language, headword, label = key
        linked = []
        for targets, meaning in word.references:
            found = [entry for target in targets for entry in self.resolve(language, target, label)]
            has_own_meaning = word.is_entry and meaning
            for entry in found:
                is_plain_form = self.entry_labels[entry] == label and not has_own_meaning
                self.add_form(headword, entry, FORM if is_plain_form else DERIVED_FORM)
            linked += found
        return linked

    def add_inflection(self, word, entry):
        is_polish = self.database.entry(entry).language == POLISH
        for kind, forms in ((FORM, word.forms), (DERIVED_FORM, word.derived_forms)):
            for form in forms:
                self.add_form(form, entry, kind)
                if is_polish and form.endswith(REFLEXIVE_ENDING):
                    self.add_form(form.removesuffix(REFLEXIVE_ENDING), entry, DERIVED_FORM)


def split_japanese_reading(senses):
    matches = [JAPANESE_READING.match(sense) for sense in senses]
    readings = unique(hiragana(SYLLABLE_SEPARATOR.sub("", match["reading"])) for match in matches if match)
    if len(readings) != 1:
        return "", senses
    return readings[0], [match["sense"] if match else sense for match, sense in zip(matches, senses)]


def other_spellings(language, headword, reading):
    spellings = [reading] if reading else []
    if headword.endswith("."):
        spellings.append(headword[:-1])
    if language == ENGLISH:
        spellings += [
            headword.replace(placeholder, pronoun)
            for placeholder, pronouns in PRONOUN_PLACEHOLDERS.items()
            if placeholder in headword.split()
            for pronoun in pronouns
        ]
    return spellings
