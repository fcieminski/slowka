import re
import sqlite3
import subprocess
import sys
from pathlib import Path

MAX_PRIORITY = 102
EXTRA_COST = 1500
PARTS_OF_SPEECH = {"名詞", "副詞", "形容詞", "動詞", "連体詞", "接続詞"}
FEATURES_BEFORE_READING = 7
KANJI = re.compile(r"[一-龯々]")
HIRAGANA_WORD = re.compile(r"[ぁ-んー]{2,}")
FROM_HIRAGANA_TO_KATAKANA = {code: code + 0x60 for code in range(ord("ぁ"), ord("ゖ") + 1)}
COMMON_WORDS = """
    SELECT headword, reading FROM entry
    WHERE priority <= ?
    ORDER BY priority, id
"""
KNOWN_WORD = r"%phl\t%phr\t%c\t%H"
UNKNOWN_WORD = "?"
END = "EOS\n"
WORD_LIST = "hiragana.dic"
SETTINGS = "mecabrc"


def common_words(dictionary):
    with sqlite3.connect(f"file:{dictionary}?mode=ro", uri=True) as database:
        rows = database.execute(COMMON_WORDS, (MAX_PRIORITY,)).fetchall()
    return [(word, reading) for word, reading in rows if KANJI.search(word) and HIRAGANA_WORD.fullmatch(reading)]


def analyses(words, mecab_words):
    command = ["mecab", "-r", "/dev/null", "-d", mecab_words, "-F", KNOWN_WORD + "\n", "-U", UNKNOWN_WORD + "\n", "-E", END]
    text = "".join(f"{word}\n" for word, _ in words)
    return subprocess.run(command, input=text, capture_output=True, text=True, check=True).stdout.split(END)


def hiragana_entry(reading, analysis):
    parts = analysis.splitlines()
    if len(parts) != 1 or parts[0] == UNKNOWN_WORD:
        return None
    left, right, cost, features = parts[0].split("\t")
    features = features.split(",")[:FEATURES_BEFORE_READING]
    if features[0] not in PARTS_OF_SPEECH:
        return None
    katakana = reading.translate(FROM_HIRAGANA_TO_KATAKANA)
    return (reading, left, right), [str(int(cost) + EXTRA_COST), *features, katakana, katakana]


def hiragana_entries(dictionary, mecab_words):
    words = common_words(dictionary)
    entries = {}
    for (_, reading), analysis in zip(words, analyses(words, mecab_words)):
        if entry := hiragana_entry(reading, analysis):
            entries.setdefault(*entry)
    return [",".join([*key, *rest]) for key, rest in entries.items()]


def write_word_list(entries, mecab_words, word_list):
    table = word_list.with_suffix(".csv")
    table.write_text("".join(f"{entry}\n" for entry in entries), encoding="utf-8")
    programs = subprocess.run(["mecab-config", "--libexecdir"], capture_output=True, text=True, check=True).stdout.strip()
    command = [f"{programs}/mecab-dict-index", "-d", mecab_words, "-u", word_list, "-f", "utf-8", "-t", "utf-8", table]
    subprocess.run(command, check=True)
    table.unlink()


def main(dictionary, mecab_words, folder):
    entries = hiragana_entries(dictionary, mecab_words)
    if not entries:
        sys.exit("The Japanese dictionary is too small. Prepare the dictionaries with tools/get_dictionaries.sh.")
    word_list = Path(folder, WORD_LIST)
    write_word_list(entries, mecab_words, word_list)
    Path(folder, SETTINGS).write_text(f"dicdir = {mecab_words}\nuserdic = {word_list}\n", encoding="utf-8")
    print(f"{len(entries)} hiragana words")


main(*sys.argv[1:])
