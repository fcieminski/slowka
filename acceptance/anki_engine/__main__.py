import argparse
import json
import sys
import tempfile
from pathlib import Path

from anki.errors import AnkiException

from checks import Checks
from modes import changed_language, changed_options, first_import, order_of_new_cards, second_import
from package import Package
from studied_collection import StudiedCollection

MODES = {
    "first": (first_import, 1),
    "second": (second_import, 2),
    "options": (changed_options, 2),
    "language": (changed_language, 2),
    "order": (order_of_new_cards, 2),
}


def main():
    options = parse_arguments()
    checks = Checks()
    with tempfile.TemporaryDirectory(prefix="slowka-anki-test-") as folder:
        packages = [Package(path, folder) for path in options.packages]
        if options.words is not None:
            checks.equal("number of words in the package", len(packages[0].words), options.words)
        check_import(checks, Path(folder) / "collection.anki2", options, packages)
    report = {"mode": options.mode, "checks": checks.results, "remarks": checks.remarks}
    print(json.dumps(report, ensure_ascii=False, indent=2))
    if checks.failed():
        sys.exit(json.dumps(checks.failed(), ensure_ascii=False))


def parse_arguments():
    parser = argparse.ArgumentParser(description="Checks an .apkg package with the real Anki engine.")
    parser.add_argument("mode", choices=MODES)
    parser.add_argument("packages", nargs="+")
    parser.add_argument("--words", type=int, help="how many words the first package should have")
    parser.add_argument(
        "--order",
        type=json.loads,
        default={},
        help='mode "order": the expected words for every language, for example {"ja": ["猫", "犬"]}',
    )
    options = parser.parse_args()
    _, package_count = MODES[options.mode]
    if len(options.packages) != package_count:
        parser.error(f'mode "{options.mode}" needs this many packages: {package_count}')
    return options


def check_import(checks, path, options, packages):
    check, _ = MODES[options.mode]
    arguments = [options.order] if options.order else []
    collection = StudiedCollection(path)
    try:
        check(checks, collection, *packages, *arguments)
    except AnkiException as error:
        checks.equal("the Anki engine accepted the package", str(error), "")
    finally:
        collection.close()


if __name__ == "__main__":
    main()
