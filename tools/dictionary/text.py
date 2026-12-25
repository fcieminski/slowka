import re
import unicodedata

KATAKANA_TO_HIRAGANA = {code: code - 0x60 for code in range(ord("ァ"), ord("ヶ") + 1)}

GLOSS_CLEANINGS = [
    (re.compile(r"\^\(\[[^\]]*\]\)|\[\d+\]|\s*\(\d+\.\d+[-,.\d]*\)"), ""),
    (re.compile(r"\((?:zob\.|zobacz) [^()]*\)"), ""),
    (re.compile(r"(?<=\S)[\s,;.:–-]*\b[Zz]ob\. .*$"), ""),
    (re.compile(r"\s+"), " "),
    (re.compile(r"\s+([,;])"), r"\1"),
    (re.compile(r"([,;])(?:\s*[,;])+"), r"\1"),
    (re.compile(r"[,;\s]+\)"), ")"),
    (re.compile(r"\([,;\s]+"), "("),
    (re.compile(r"\s*\(\)"), ""),
]


def normalized(text):
    lowercase = "".join(character.lower() for character in unicodedata.normalize("NFKC", text))
    return unicodedata.normalize("NFKC", lowercase).replace("’", "'").replace("\u00ad", "").replace("\u0301", "")


def hiragana(text):
    return text.translate(KATAKANA_TO_HIRAGANA)


def unique(items):
    return list(dict.fromkeys(items))


def cleaned_gloss(gloss):
    for pattern, replacement in GLOSS_CLEANINGS:
        gloss = pattern.sub(replacement, gloss)
    return gloss.strip(" ,;:").removeprefix("/ ")
