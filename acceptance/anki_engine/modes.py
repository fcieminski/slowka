from constants import FIELDS, STUDY
from contents import check_contents
from studied_collection import fields_of


def first_import(checks, collection, package):
    checks.equal("import result", collection.add(package), import_result(new=len(package.words)))
    check_contents(checks, collection, package)
    checks.none("cards in the wrong deck", collection.cards_in_wrong_decks(package))
    repeated = collection.add(package, with_scheduling=True, with_deck_configs=True, merge_notetypes=True)
    checks.equal(
        "import with every option of the import window selected", repeated["unchanged"], len(package.words)
    )


def second_import(checks, collection, first, second):
    earlier = first.identifiers()
    now = second.identifiers()
    checks.none(
        "the same word with a different identifier",
        [word for word, guid in earlier.items() if now.get(word, guid) != guid],
    )
    changed = second.changed_since(first)
    unchanged = first.words.keys() & second.words.keys() - changed
    checks.equal(
        "the packages fit this test: there is a changed and an unchanged word", bool(changed and unchanged), True
    )
    if checks.failed():
        return
    collection.add_and_study(first)
    corrected = min(unchanged)
    correct_by_hand(collection, corrected)
    before = collection.progress()

    new = second.words.keys() - first.words.keys()
    checks.equal(
        "result of the second import",
        collection.add(second),
        import_result(new=len(new), updated=len(changed), unchanged=len(unchanged)),
    )
    notes = collection.notes()
    checks.equal("number of notes without duplicates", len(notes), len(first.words.keys() | second.words.keys()))
    checks.none(
        "changed words without the new content",
        [second.plain_words[guid] for guid in changed if fields_of(notes[guid]) != second.words[guid]],
    )
    checks.none("cards with lost study progress", changed_progress(before, collection.progress()))
    checks.equal(
        "correction made by hand in Anki to an unchanged word", notes[corrected][FIELDS.MEANING], STUDY.CORRECTION
    )
    checks.equal("tag added in Anki to an unchanged word", notes[corrected].tags, [STUDY.TAG])
    checks.equal("a third import of the same package changes nothing", collection.add(second)["updated"], 0)
    checks.none("missing recordings", collection.missing_recordings())
    checks.equal("integrity of the Anki database", collection.is_intact(), True)


def changed_options(checks, collection, first, second):
    checks.none(
        "the reverse card or audio was already on in the first package",
        [word[FIELDS.WORD] for word in first.words.values() if word[FIELDS.REVERSE_CARD] or word[FIELDS.AUDIO]],
    )
    checks.equal(
        "the second package has the reverse card and audio",
        [any(word[field] for word in second.words.values()) for field in (FIELDS.REVERSE_CARD, FIELDS.AUDIO)],
        [True, True],
    )
    import_after_study(checks, collection, first, second, import_result(updated=len(second.words)))
    checks.none("cards in the wrong deck", collection.cards_in_wrong_decks(second))


def changed_language(checks, collection, first, second):
    moved = [
        guid
        for guid, word in second.words.items()
        if word[FIELDS.LANGUAGE] != first.words[guid][FIELDS.LANGUAGE]
    ]
    checks.equal("number of words with a changed language", len(moved), 1)
    changed = second.changed_since(first)
    expected = import_result(updated=len(changed), unchanged=len(second.words) - len(changed))
    import_after_study(checks, collection, first, second, expected)
    checks.remarks = [
        f"{card}. Anki does not move existing cards during an import, their deck has to be changed by hand."
        for card in collection.cards_in_wrong_decks(second)
    ]


def order_of_new_cards(checks, collection, first, second, order):
    collection.add(first)
    collection.add(second)
    fronts = [(card.due, fields_of(card.note())) for card in collection.cards().values() if card.ord == 0]
    for language, expected in order.items():
        found = sorted((due, word[FIELDS.WORD]) for due, word in fronts if word[FIELDS.LANGUAGE] == language)
        checks.equal(f"order of new cards ({language})", [word for _, word in found], expected)
    before = collection.progress()
    collection.is_intact()
    checks.none(
        "cards moved by the check of the Anki database", changed_progress(before, collection.progress())
    )


def import_result(new=0, updated=0, unchanged=0):
    return {"new": new, "updated": updated, "unchanged": unchanged, "conflicting": 0}


def import_after_study(checks, collection, first, second, expected):
    collection.add_and_study(first)
    before = collection.progress()
    checks.equal("result of the second import", collection.add(second), expected)
    checks.none("cards with lost study progress", changed_progress(before, collection.progress()))
    check_contents(checks, collection, second)


def correct_by_hand(collection, guid):
    note = collection.notes()[guid]
    note[FIELDS.MEANING] = STUDY.CORRECTION
    note.tags = [STUDY.TAG]
    collection.anki.update_note(note)


def changed_progress(before, after):
    return [key for key, state in before.items() if after.get(key) != state]
