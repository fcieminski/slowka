class FIELDS:
    WORD = "Słowo"
    FURIGANA = "Furigana"
    MEANING = "Znaczenie"
    AUDIO = "Wymowa"
    LANGUAGE = "Język"
    REVERSE_CARD = "Karta odwrotna"


class STUDY:
    INTERVAL_DAYS = 30
    REVIEWS = 5
    REVIEW_TYPE = 2
    CORRECTION = "MY CORRECTION"
    TAG = "mytag"


PACKAGE_DATABASE = "collection.anki21"
PACKAGE_MEDIA_LIST = "media"
FIELD_SEPARATOR = "\x1f"
RECORDING_NAME = r"[a-z0-9]+\.mp3"
SENTENCE = r'<div class="sentence">.*?</div>'
HIDDEN_READING = ".question .sentence b rt, .question .sentence .answer rt { display: none; }"
