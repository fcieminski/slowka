#!/usr/bin/env python3
import argparse
import os
import sys
import time
from collections import Counter

from checks import anki, application, images, sound, storage, words
from command_line import MissingProgram, build_command_line_tool
from constants import DEFAULT_DEVELOPER_DIR

CHECKS = {
    "signing": application.signing,
    "japanese-words": words.japanese_words,
    "english-words": words.english_words,
    "japanese-inflection": words.japanese_inflection,
    "inflection": words.inflection,
    "languages": words.languages,
    "choice": words.choice,
    "context": words.context,
    "clean-images": images.clean_images,
    "worksheet-scan": images.worksheet_scan,
    "furigana": images.furigana,
    "no-furigana": images.no_furigana,
    "columns": images.columns,
    "single-kanji": images.single_kanji,
    "difficult-pages": images.difficult_pages,
    "mixed-lines": images.mixed_lines,
    "anki-import": anki.anki_import,
    "anki-reimport": anki.anki_reimport,
    "anki-order": anki.anki_order,
    "loudness": sound.loudness,
    "service": application.service,
    "duplicates": storage.duplicates,
    "storage": storage.storage,
    "offline": application.offline,
}
PASSED = "OK"
FAILED = "FAILED"
SKIPPED = "SKIPPED"


def main():
    names = chosen_checks()
    choose_xcode()
    build_command_line_tool()
    outcomes = Counter(run_check(name) for name in names)
    print(f"{outcomes[PASSED]} passed, {outcomes[FAILED]} failed, {outcomes[SKIPPED]} skipped")
    sys.exit(1 if outcomes[FAILED] else 0)


def chosen_checks():
    parser = argparse.ArgumentParser(description="Checks the whole program on real words, images and Anki packages.")
    parser.add_argument("names", nargs="*", metavar="check", help="without a name all checks are run")
    parser.add_argument("--list", action="store_true", help="print the names of the checks")
    options = parser.parse_args()
    if options.list:
        print("\n".join(CHECKS))
        sys.exit()
    unknown = [name for name in options.names if name not in CHECKS]
    if unknown:
        sys.exit(f"Unknown checks: {', '.join(unknown)}. Available checks:\n" + "\n".join(CHECKS))
    return options.names or list(CHECKS)


def choose_xcode():
    if "DEVELOPER_DIR" not in os.environ:
        os.environ["DEVELOPER_DIR"] = DEFAULT_DEVELOPER_DIR
        os.environ.pop("SDKROOT", None)


def run_check(name):
    started = time.time()
    try:
        summary = CHECKS[name]()
        outcome = PASSED
    except MissingProgram as error:
        summary = str(error)
        outcome = SKIPPED
    except Exception as error:
        summary = f"{type(error).__name__}: {error}"
        outcome = FAILED
    print(f"{outcome:8}{name}: {summary} [{time.time() - started:.0f} s]", flush=True)
    return outcome


if __name__ == "__main__":
    main()
