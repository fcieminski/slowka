import html
import re
from pathlib import Path

from constants import FIELDS, HIDDEN_READING, RECORDING_NAME, SENTENCE
from package import normalized
from studied_collection import fields_of


def check_contents(checks, collection, package):
    notes = collection.notes()
    cards = collection.cards()
    checks.equal("number of notes", len(notes), len(package.words))
    checks.equal("number of cards", len(cards), len(package.cards))
    checks.none("unneeded files in the package", package.unneeded_files)
    checks.none("missing recordings", collection.missing_recordings())
    checks.none(
        "recordings with capital letters or characters other than a–z and 0–9",
        [name for name in package.recordings.values() if not re.fullmatch(RECORDING_NAME, name)],
    )
    checks.none("empty cards", [entry.note_id for entry in collection.anki.get_empty_cards().notes])
    check_cards(checks, collection, package, notes, cards)
    checks.equal("integrity of the Anki database", collection.is_intact(), True)


def check_cards(checks, collection, package, notes, cards):
    media_folder = Path(collection.anki.media.dir())
    errors = {}
    for (guid, number), card in cards.items():
        word = package.plain_words[guid]
        conditions = card_conditions(card.render_output(), number, word, fields_of(notes[guid]), media_folder)
        for error, is_met in conditions.items():
            found = errors.setdefault(error, [])
            if not is_met:
                found.append(f"{word} (card {number})")
    for error, found in errors.items():
        checks.none(error, found)


def card_conditions(output, number, word, fields, media_folder):
    front = output.question_text
    back = output.answer_text
    recordings = [tag.filename for tag in output.answer_av_tags]
    expected_recordings = re.findall(r"\[sound:(.+?)\]", fields[FIELDS.AUDIO])
    is_reverse = number > 0
    return {
        "word not shown literally": word in page_text(without_readings(back) if is_reverse else front),
        "reading of the word on the front": not shows_reading_of_word(front, output.css, fields[FIELDS.FURIGANA]),
        "no furigana in the sentence": has_furigana_in_sentence(back, fields[FIELDS.FURIGANA]),
        "wrong furigana on the back": has_right_furigana(back, fields[FIELDS.FURIGANA], word),
        "audio on the front": not output.question_av_tags,
        "wrong audio on the back": recordings == expected_recordings
        and all((media_folder / recording).is_file() for recording in recordings),
        "no meaning on the back": page_text(fields[FIELDS.MEANING]) in page_text(back),
        "gap gives the word away": not is_reverse or f"<b>{html.escape(word, quote=False)}</b>" not in front,
    }


def shows_reading_of_word(front, css, furigana):
    is_hidden = 'class="note question"' in front and HIDDEN_READING in css
    is_in_word = re.search(r"<b>(?:(?!</b>).)*<rt>", front) is not None
    is_outside_sentence = "<rt>" in re.sub(SENTENCE, "", front)
    return is_outside_sentence or (is_in_word and not is_hidden) or tells_reading_around_word(front, furigana)


def tells_reading_around_word(front, furigana):
    readings = re.findall(r"([^\s\[\]]+)\[(.+?)\]", furigana)
    shown = re.findall(r"<ruby>(.*?)<rt>(.*?)</rt></ruby>", re.sub(r"<b>.*?</b>", "", front))
    return any(base in word and kana in reading for base, kana in readings for word, reading in shown)


def has_furigana_in_sentence(back, furigana):
    sentence = re.search(SENTENCE, back)
    return not furigana or sentence is None or "<rt>" in sentence[0]


def has_right_furigana(back, furigana, word):
    pieces = re.findall(r"<ruby><rb>(.*?)</rb><rt>(.*?)</rt></ruby>", back)
    readings_above_kana = [
        writing for writing, _ in pieces if re.search(r"^[ぁ-ゖ]|[ぁ-ゖ]$", writing) and writing != word
    ]
    return (
        len(pieces) == furigana.count("[")
        and not readings_above_kana
        and word in page_text(without_readings(back))
    )


def without_readings(page):
    return re.sub(r"<rt>.*?</rt>", "", page)


def page_text(page):
    return normalized(html.unescape(re.sub(r"<[^>]*>", "", page.replace("<br>", "\n"))))
