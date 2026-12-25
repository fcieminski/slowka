from anki.collection import Collection, ImportAnkiPackageOptions, ImportAnkiPackageRequest

from constants import STUDY
from package import normalized


class StudiedCollection:
    def __init__(self, path):
        self.anki = Collection(str(path))

    def close(self):
        self.anki.close()

    def add(self, package, **options):
        request = ImportAnkiPackageRequest(package_path=package.path, options=ImportAnkiPackageOptions(**options))
        log = self.anki.import_anki_package(request).log
        return {
            "new": len(log.new),
            "updated": len(log.updated),
            "unchanged": len(log.duplicate),
            "conflicting": len(log.conflicting),
        }

    def add_and_study(self, package):
        self.add(package)
        for card in self.cards().values():
            card.type = STUDY.REVIEW_TYPE
            card.queue = STUDY.REVIEW_TYPE
            card.ivl = STUDY.INTERVAL_DAYS
            card.reps = STUDY.REVIEWS
            card.due = STUDY.INTERVAL_DAYS
            self.anki.update_card(card)

    def notes(self):
        return {note.guid: note for note in map(self.anki.get_note, self.anki.find_notes(""))}

    def cards(self):
        cards = map(self.anki.get_card, self.anki.find_cards(""))
        return {(card.note().guid, card.ord): card for card in cards}

    def progress(self):
        return {key: (card.type, card.queue, card.ivl, card.reps, card.due) for key, card in self.cards().items()}

    def missing_recordings(self):
        return self.anki.media.check().missing

    def is_intact(self):
        return self.anki.fix_integrity()[1]

    def cards_in_wrong_decks(self, package):
        decks = {key: self.anki.decks.name(card.did) for key, card in self.cards().items()}
        return [
            f"{package.plain_words[key[0]]}: {deck} instead of {package.cards[key]}"
            for key, deck in decks.items()
            if deck != package.cards[key]
        ]


def fields_of(note):
    return {name: normalized(value) for name, value in note.items()}
