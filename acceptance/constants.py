from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA_FOLDER = ROOT / "acceptance/data"
IMAGE_FOLDER = DATA_FOLDER / "images"
TEST_DATA_FOLDER = ROOT / "test-data"
DICTIONARIES = ROOT / "Resources/dictionaries"
COMMAND_LINE_TOOL = ROOT / ".build/release/slowka-cli"
DEFAULT_DEVELOPER_DIR = "/Applications/Xcode.app/Contents/Developer"

APP = ROOT / "Kotobako.app"
APP_PROGRAM = APP / "Contents/MacOS/Slowka"
APP_PROCESS = "Slowka"
APP_START_SECONDS = 3
BUILD_SCRIPT = ROOT / "build.sh"
SERVICE_CALLER = ROOT / "acceptance/call_service.swift"

ANKI_ENGINE = ROOT / "acceptance/anki_engine"
ANKI_PYTHON = ROOT / "tools/.anki-test/bin/python"
ANKI_INSTALLATION = "python3 -m venv tools/.anki-test && tools/.anki-test/bin/python -m pip install anki==26.11"

THREADS = 4
MAX_SHOWN_ERRORS = 12
MAX_SHOWN_OUTPUT = 600

JAPANESE = "ja"
ENGLISH = "en"
POLISH = "pl"
GERMAN = "de"
FROM_DICTIONARY = "dictionary"


class REQUIRED_PERCENT:
    ALL = 100
    ENGLISH_WORDS = 98
    HARD_ENGLISH_WORDS = 95
    JAPANESE_FORMS = 90
    FORMS = 95
    LANGUAGES_OF_COMMON_WORDS = 98
    LANGUAGES_WITHOUT_SENTENCE = 97
    LANGUAGES_WITH_SENTENCE = 99
    JAPANESE_HOMOGRAPHS = 98
    ENGLISH_PARTS_OF_SPEECH = 94
    WORDS_UNDER_POINTS = 99
    WORKSHEET_PHRASES = 95
    COLUMN_IMAGES = 97
    SINGLE_KANJI = 95
    LINES_OF_TALL_PAGE = 99


class MAX_PERCENT:
    CERTAIN_LANGUAGE_ERRORS = 1
    WORDS_TO_REVIEW = 10
    WRONG_CHARACTERS_IN_CLEAN_IMAGE = 2
    WRONG_CHARACTERS_WITH_FURIGANA = 3
    WRONG_CHARACTERS_WITHOUT_FURIGANA = 1
    WRONG_CHARACTERS_IN_COLUMNS = 10


FIRST_MEANINGS = {
    "秋": ("あき", "jesień"),
    "頭": ("あたま", "głowa"),
    "辛い": ("からい", "ostry"),
    "人": ("ひと", "osoba"),
}

CHECKED_CHARACTER_STEP = 17
WORKSHEET_IMAGE = "worksheet-scan.jpg"
TALL_PAGE_IMAGE = "page-tall.png"
TALL_PAGE_LINES = 126

ANKI_WORDS = [
    ("見つけました", "駅の近くで新しいレストランを見つけました。"),
    ("図書館", "昨日、図書館で本を借りました。"),
    ("お金持ち", ""),
    ("コーヒー", "コーヒーを飲みますか。"),
    ("thorough", "She did a thorough review of the plan."),
    ("gave up", "She gave up smoking."),
    ("Blorptang", "Blorptang <b>&</b> friends."),
    ("żółw", "Żółw idzie powoli."),
]
ANKI_WORD_COUNT = ("--words", len(ANKI_WORDS))
ANKI_ORDER_START = 1_798_000_000
SECONDS_PER_DAY = 86_400
SECONDS_TO_NEXT_TIMESTAMP = 1.1

SPOKEN_WORDS = {
    JAPANESE: ["図書館", "食べる", "水"],
    ENGLISH: ["thorough", "water", "neighbour"],
    POLISH: ["biblioteka", "żółw", "dom"],
}
SOUND_FRAMES_PER_SECOND = 50
LOUDEST_TO_SILENT_POWER = 316
FULL_SCALE_SAMPLE = 32768
MAX_SAMPLE = 32700
MIN_LOUDNESS_DECIBELS = -30
MAX_LOUDNESS_DIFFERENCE_DECIBELS = 3

SERVICE_WORDS = ["thorough", "neglect", "borrow"]
MAX_SERVICE_SECONDS = 1
NETWORK_NAMES = r"URLSession|NSURLConnection|CFNetwork|CFSocket|CFStream|NWConnection|import Network|getaddrinfo|\bsocket\("
NETWORK_FILES = {"Sync/SyncClient.swift", "SlowkaApp/Dictionaries/DictionarySite.swift"}
