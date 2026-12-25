import sqlite3
from collections import defaultdict
from typing import NamedTuple

import queries
from constants import DATABASE_VERSION, LOWEST_PRIORITY, SCHEMA_FILE, SOURCES
from text import normalized


class Entry(NamedTuple):
    id: int
    language: str
    headword: str
    reading: str
    part_of_speech: int
    source: int
    senses: str
    priority: int


class Database:
    def __init__(self):
        self.entries = []
        self.parts_of_speech = {}
        self.forms = defaultdict(dict)

    def entry(self, identifier):
        return self.entries[identifier - 1]

    def add_entry(self, language, headword, reading, label, jmdict, source, senses, priority=LOWEST_PRIORITY):
        identifier = len(self.entries) + 1
        part_of_speech = self.parts_of_speech.setdefault((label, "\n".join(jmdict)), len(self.parts_of_speech) + 1)
        senses = "\n".join(senses)
        self.entries.append(Entry(identifier, language, headword, reading, part_of_speech, source, senses, priority))
        return identifier

    def add_form(self, language, text, entry, order, inflected=False, headword=None, reading=None):
        found = self.forms[(normalized(text), language)]
        if entry not in found or order < found[entry][0]:
            found[entry] = (order, int(inflected), headword, reading)

    def form_rows(self):
        for (text, language), found in sorted(self.forms.items()):
            ordered = sorted(found.items(), key=lambda item: (item[1][0], item[0]))
            for position, (entry, (order, inflected, headword, reading)) in enumerate(ordered):
                rank = order if isinstance(order, int) else position
                yield text, language, rank, entry, inflected, headword, reading

    def write(self, path, download_dates):
        temporary = path.with_name(path.name + ".tmp")
        temporary.unlink(missing_ok=True)
        connection = sqlite3.connect(temporary)
        connection.execute(queries.DISABLE_JOURNAL)
        connection.executescript(SCHEMA_FILE.read_text(encoding="utf-8"))
        connection.execute(queries.SET_VERSION.format(version=DATABASE_VERSION))
        connection.executemany(
            queries.INSERT_SOURCE,
            [(source, *SOURCES[source], date) for source, date in download_dates.items()],
        )
        connection.executemany(
            queries.INSERT_PART_OF_SPEECH,
            [(*names, identifier) for names, identifier in self.parts_of_speech.items()],
        )
        connection.executemany(queries.INSERT_ENTRY, self.entries)
        connection.executemany(queries.INSERT_FORM, self.form_rows())
        connection.commit()
        connection.execute(queries.ANALYZE)
        connection.execute(queries.VACUUM)
        connection.close()
        temporary.replace(path)


def is_current(path):
    if not path.exists():
        return False
    connection = sqlite3.connect(path)
    version = connection.execute(queries.READ_VERSION).fetchone()[0]
    connection.close()
    return version == DATABASE_VERSION
