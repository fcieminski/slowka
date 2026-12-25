from collections import Counter, defaultdict
from os.path import commonprefix

from constants import POLISH
from wiktionary_constants import ADJECTIVE, ADVERB, DECLENSIONS, DECLINED_LIKE_ADJECTIVE, NUMERAL, POLISH_FORMS, PRONOUN


class Analogy:
    MAX_ENDING_LENGTH = 5
    MIN_MODELS = 3
    MIN_SHARE_OF_MODELS = 0.5

    def __init__(self, words):
        self.rules = defaultdict(Counter)
        self.models = Counter()
        for headword, word in words:
            rules = {self.rule(headword, form) for form in word.forms + word.derived_forms}
            for ending in self.endings(headword, word):
                self.rules[ending].update(rules)
                self.models[ending] += 1

    def endings(self, headword, word):
        longest = min(self.MAX_ENDING_LENGTH, len(headword))
        return [(word.inflection, headword[-length:]) for length in range(longest, 0, -1)]

    @staticmethod
    def rule(headword, form):
        shared = len(commonprefix([headword, form]))
        return len(headword) - shared, form[shared:]

    def forms(self, headword, word):
        for ending in self.endings(headword, word):
            if self.models[ending] >= self.MIN_MODELS:
                required = self.MIN_SHARE_OF_MODELS * self.models[ending]
                rules = [rule for rule, count in self.rules[ending].items() if count >= required]
                return [headword[: len(headword) - removed] + added for removed, added in rules]
        return []


def complete_polish_forms(words):
    declensions = defaultdict(list)
    for (language, headword, label), word in words.items():
        if language != POLISH or " " in headword:
            continue
        if label in (PRONOUN, NUMERAL, ADVERB):
            word.forms += POLISH_FORMS.get(headword, "").split()
        declension = find_declension(headword, label)
        if declension:
            declensions[declension].append((headword, word))
    for group in declensions.values():
        add_forms_by_analogy(group)


def find_declension(headword, label):
    if label in (PRONOUN, NUMERAL) and DECLINED_LIKE_ADJECTIVE.search(headword):
        return ADJECTIVE
    return DECLENSIONS.get(label)


def add_forms_by_analogy(group):
    analogy = Analogy((headword, word) for headword, word in group if word.forms)
    for headword, word in group:
        if not word.forms:
            word.derived_forms = analogy.forms(headword, word)
