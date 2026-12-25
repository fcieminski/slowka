import json
import sqlite3
import unicodedata
import zipfile
from contextlib import closing
from pathlib import Path

from constants import (
    FIELD_SEPARATOR,
    FIELDS,
    PACKAGE_DATABASE,
    PACKAGE_MEDIA_LIST,
)
from queries import SELECT_CARDS, SELECT_NOTES, SELECT_TYPES_AND_DECKS


class Package:
    def __init__(self, path, folder):
        self.path = str(Path(path).resolve())
        database = Path(folder) / f"{Path(path).name}.anki21"
        with zipfile.ZipFile(path) as archive:
            database.write_bytes(archive.read(PACKAGE_DATABASE))
            self.recordings = json.loads(archive.read(PACKAGE_MEDIA_LIST))
            self.unneeded_files = set(archive.namelist()) - {PACKAGE_DATABASE, PACKAGE_MEDIA_LIST, *self.recordings}
        with closing(sqlite3.connect(database)) as connection:
            self.read_database(connection)

    def read_database(self, connection):
        types, decks = map(json.loads, connection.execute(SELECT_TYPES_AND_DECKS).fetchone())
        field_names = [field["name"] for note_type in types.values() for field in note_type["flds"]]
        self.words = {}
        self.plain_words = {}
        for guid, plain_word, fields in connection.execute(SELECT_NOTES):
            self.words[guid] = dict(zip(field_names, map(normalized, fields.split(FIELD_SEPARATOR))))
            self.plain_words[guid] = normalized(str(plain_word))
        self.cards = {
            (guid, number): decks[str(deck)]["name"] for guid, number, deck in connection.execute(SELECT_CARDS)
        }

    def identifiers(self):
        return {
            (fields[FIELDS.WORD], fields[FIELDS.FURIGANA], fields[FIELDS.LANGUAGE]): guid
            for guid, fields in self.words.items()
        }

    def changed_since(self, earlier):
        return {guid for guid, fields in self.words.items() if earlier.words.get(guid, fields) != fields}


def normalized(text):
    return unicodedata.normalize("NFC", text)
