import tempfile

from command_line import slowka, slowka_results
from constants import JAPANESE, POLISH


def duplicates():
    sentence = "鍵を見つける。"
    with tempfile.TemporaryDirectory() as folder:
        slowka("add", "見つけました", data=folder)
        second = slowka_results("add", "見つける", "--sentence", sentence, data=folder)[0]
        saved = slowka_results("list", data=folder)
    assert len(saved) == 1 and second["sentence"] == sentence, saved
    return "one entry, sentence added"


def storage():
    with tempfile.TemporaryDirectory() as folder:
        for text in ("図書館", "pet", "house"):
            slowka("add", text, data=folder)
        slowka("language", "pet", POLISH, data=folder)
        slowka("delete", "house", data=folder)
        saved = {word["headword"]: word["language"] for word in slowka_results("list", data=folder)}
    assert saved == {"図書館": JAPANESE, "pet": POLISH}, saved
    return str(saved)
