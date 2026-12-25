import argparse
import sys
import time
from pathlib import Path

from constants import (
    DATABASE_FILE,
    DATABASE_VERSION,
    MAZUREK_FILE_COUNT,
    MAZUREK_FILES,
    MAZUREK_FOLDER,
    MAZUREK_SOURCE,
    WIKTIONARY_FILE,
    WIKTIONARY_SOURCE,
    WIKTIONARY_URL,
)
from database import Database, is_current
from mazurek import add_mazurek
from wiktionary import add_wiktionary


def main():
    options = parse_arguments()
    if is_current(options.output):
        print(f"{options.output} already has version {DATABASE_VERSION}. Delete it to build it again.")
        return
    if not options.wiktionary.exists():
        sys.exit(f"The Polish Wiktionary is missing. Download {WIKTIONARY_URL} and save it as {options.wiktionary}")
    mazurek_files = sorted(options.mazurek.glob(MAZUREK_FILES))
    if len(mazurek_files) not in (0, MAZUREK_FILE_COUNT):
        sys.exit(f"{options.mazurek} has {len(mazurek_files)} of {MAZUREK_FILE_COUNT} {MAZUREK_FILES} files")
    build(options, mazurek_files)


def parse_arguments():
    parser = argparse.ArgumentParser(
        prog="python3 -I tools/dictionary",
        description="Builds the database from Mazurek's Japanese dictionary and the Polish Wiktionary.",
    )
    parser.add_argument("--mazurek", type=Path, default=MAZUREK_FOLDER, help=f"folder with the {MAZUREK_FILES} files")
    parser.add_argument("--wiktionary", type=Path, default=WIKTIONARY_FILE, help=f"file from {WIKTIONARY_URL}")
    parser.add_argument("--output", type=Path, default=DATABASE_FILE)
    return parser.parse_args()


def build(options, mazurek_files):
    started = time.time()
    database = Database()
    download_dates = {}
    if mazurek_files:
        add_mazurek(database, mazurek_files)
        download_dates[MAZUREK_SOURCE] = file_date(mazurek_files[0])
    else:
        warn_about_missing_mazurek(options.mazurek)
    add_wiktionary(database, options.wiktionary)
    download_dates[WIKTIONARY_SOURCE] = file_date(options.wiktionary)
    database.write(options.output, download_dates)
    form_count = sum(map(len, database.forms.values()))
    megabytes = options.output.stat().st_size / 1e6
    seconds = time.time() - started
    print(f"{len(database.entries)} entries, {form_count} forms, {megabytes:.0f} MB, {seconds:.0f} s")


def warn_about_missing_mazurek(folder):
    print(
        f"WARNING: there are no {MAZUREK_FILES} files in {folder}.\n"
        "The dictionary will come from the Polish Wiktionary only and will know far fewer Japanese words.",
        file=sys.stderr,
        flush=True,
    )


def file_date(path):
    return time.strftime("%Y-%m-%d", time.localtime(path.stat().st_mtime))


if __name__ == "__main__":
    main()
