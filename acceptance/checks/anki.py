import json
import sqlite3
import tempfile
import time
from contextlib import closing

from command_line import CommandFailed, MissingProgram, run, slowka
from constants import (
    ANKI_ENGINE,
    ANKI_INSTALLATION,
    ANKI_ORDER_START,
    ANKI_PYTHON,
    ANKI_WORD_COUNT,
    ANKI_WORDS,
    ENGLISH,
    GERMAN,
    JAPANESE,
    SECONDS_PER_DAY,
    SECONDS_TO_NEXT_TIMESTAMP,
)
from queries import SET_CREATION_TIME


def anki_import():
    require_anki()
    with tempfile.TemporaryDirectory() as folder:
        add_anki_words(folder)
        return check_import(folder, "first", export(folder, "full", "--reverse"), *ANKI_WORD_COUNT)


def anki_reimport():
    require_anki()
    with tempfile.TemporaryDirectory() as folder:
        add_anki_words(folder)
        basic = export(folder, "basic", "--no-audio")
        full = export(folder, "full", "--reverse")
        with_new_options = export(folder, "new-options", "--reverse", "--new-options")
        summaries = [check_import(folder, "options", basic, with_new_options, *ANKI_WORD_COUNT)]
        time.sleep(SECONDS_TO_NEXT_TIMESTAMP)
        slowka("correct", "thorough", "gruntowny (poprawione)", data=folder)
        corrected = export(folder, "corrected", "--reverse")
        summaries.append(check_import(folder, "second", full, corrected, *ANKI_WORD_COUNT))
        time.sleep(SECONDS_TO_NEXT_TIMESTAMP)
        slowka("language", "Blorptang", GERMAN, data=folder)
        moved = export(folder, "moved", "--reverse")
        summaries.append(check_import(folder, "language", corrected, moved, *ANKI_WORD_COUNT))
    return "; ".join(summaries)


def anki_order():
    require_anki()
    expected = {JAPANESE: ["猫", "犬", "鳥", "魚"], ENGLISH: ["cat", "dog"]}
    with tempfile.TemporaryDirectory() as folder:
        add_words_from_days(folder, {"犬": 3, "cat": 2, "猫": 1})
        first = export(folder, "first", "--no-audio")
        slowka("delete", "猫", data=folder)
        add_words_from_days(folder, {"魚": 6, "dog": 5, "鳥": 4})
        second = export(folder, "second", "--no-audio")
        return check_import(folder, "order", first, second, "--order", json.dumps(expected, ensure_ascii=False))


def require_anki():
    try:
        run(ANKI_PYTHON, "-c", "import anki")
    except (FileNotFoundError, CommandFailed):
        raise MissingProgram(f"the anki package is missing, install it with Python 3.10 or newer: {ANKI_INSTALLATION}") from None


def add_anki_words(folder):
    for text, sentence in ANKI_WORDS:
        slowka("add", text, "--sentence", sentence, data=folder)


def add_words_from_days(folder, days):
    for word, day in days.items():
        slowka("add", word, data=folder)
        with closing(sqlite3.connect(f"{folder}/slowka.sqlite")) as database, database:
            database.execute(SET_CREATION_TIME, [ANKI_ORDER_START + day * SECONDS_PER_DAY, word])


def export(folder, name, *options):
    package = f"{folder}/{name}.apkg"
    slowka("export", package, *options, data=folder)
    return package


def check_import(folder, mode, *arguments):
    report = json.loads(run(ANKI_PYTHON, ANKI_ENGINE, mode, *arguments, folder=folder))
    return f"{mode}: {len(report['checks'])} checks passed"
