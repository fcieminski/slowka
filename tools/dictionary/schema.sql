CREATE TABLE source (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    license TEXT NOT NULL,
    license_url TEXT NOT NULL,
    url TEXT NOT NULL,
    downloaded TEXT NOT NULL
);

CREATE TABLE part_of_speech (
    id INTEGER PRIMARY KEY,
    label TEXT NOT NULL,
    jmdict TEXT NOT NULL
);

CREATE TABLE entry (
    id INTEGER PRIMARY KEY,
    language TEXT NOT NULL,
    headword TEXT NOT NULL,
    reading TEXT NOT NULL,
    part_of_speech INTEGER NOT NULL,
    source INTEGER NOT NULL,
    senses TEXT NOT NULL,
    priority INTEGER NOT NULL
);

CREATE TABLE form (
    text TEXT NOT NULL,
    language TEXT NOT NULL,
    rank INTEGER NOT NULL,
    entry INTEGER NOT NULL,
    inflected INTEGER NOT NULL,
    headword TEXT,
    reading TEXT,
    PRIMARY KEY (text, language, rank, entry)
) WITHOUT ROWID;
