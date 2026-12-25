from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCHEMA_FILE = Path(__file__).with_name("schema.sql")
DATABASE_FILE = ROOT / "Resources/dictionaries.sqlite"
DATABASE_VERSION = 2

MAZUREK_FOLDER = ROOT / "source-data/mazurek"
MAZUREK_FILES = "word2.xml_*"
MAZUREK_FILE_COUNT = 32
WIKTIONARY_FILE = ROOT / "source-data/wiktionary/raw-wiktextract-data.jsonl.gz"
WIKTIONARY_URL = "https://kaikki.org/plwiktionary/raw-wiktextract-data.jsonl.gz"

MAZUREK_SOURCE = 1
WIKTIONARY_SOURCE = 2
SOURCES = {
    MAZUREK_SOURCE: (
        "Słownik japońsko-polski",
        "Fryderyk Mazurek, CC BY-NC-SA 4.0, na podstawie JMdict/EDRDG",
        "https://creativecommons.org/licenses/by-nc-sa/4.0/deed.pl",
        "https://archive.softwareheritage.org/swh:1:rev:21f3d17e608350f325ceee1c2b30023931cbabb5",
    ),
    WIKTIONARY_SOURCE: (
        "Polski Wikisłownik",
        "CC BY-SA 4.0, wyciąg z kaikki.org",
        "https://creativecommons.org/licenses/by-sa/4.0/deed.pl",
        "https://pl.wiktionary.org",
    ),
}

JAPANESE = "ja"
POLISH = "pl"
ENGLISH = "en"

LOWEST_PRIORITY = 255
