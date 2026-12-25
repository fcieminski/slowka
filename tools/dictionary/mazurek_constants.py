import re

POLISH_GLOSS = "pol"
LANGUAGE_ATTRIBUTE = "{http://www.w3.org/XML/1998/namespace}lang"
USUALLY_KANA = "word usually written using kana alone"
SEARCH_ONLY = {"search-only kanji form", "search-only kana form"}
MAIN_MARKS = {"ichi1", "news1", "spec1", "gai1"}
FREQUENCY_MARK = "nf"
UNKNOWN_FREQUENCY = 99
UNKNOWN_PRIORITY = 999
FIRST_PRIORITY_OUTSIDE_LESSONS = 100
MAX_LABELS = 2

MISSING_GLOSS = re.compile(r"\?{2,}")
UNSURE_MARK = "???"
LOANWORD_ORIGIN = re.compile(r"(^|[,;] )(ang|and|fra|niem|chin|łać|łac|wło|por|kor|ros|hol|hisz|his|szwe)\.?: .*$")

NUMBER = re.compile("[0-9０-９〇一二三四五六七八九十]+")
NOT_NUMBER_WORDS = {"十分", "一日", "二三日"}

PARTICLE = "particle"
COUNTER = "counter"
AFFIXES = {"przyrostek", "przedrostek", "klasyfikator"}
AUXILIARIES = {"wyraz posiłkowy", "czasownik posiłkowy"}

LABELS = {
    "noun (common) (futsuumeishi)": "rzeczownik",
    "noun or participle which takes the aux. verb suru": "czasownik z する",
    "nouns which may take the genitive case particle 'no'": "przymiotnik na の",
    "adjectival nouns or quasi-adjectives (keiyodoshi)": "przymiotnik na な",
    "adjective (keiyoushi)": "przymiotnik na い",
    "adjective (keiyoushi) - yoi/ii class": "przymiotnik na い",
    "auxiliary adjective": "przymiotnik posiłkowy",
    "'taru' adjective": "przymiotnik na たる",
    "'ku' adjective (archaic)": "przymiotnik dawny",
    "'shiku' adjective (archaic)": "przymiotnik dawny",
    "archaic/formal form of na-adjective": "przymiotnik dawny",
    "pre-noun adjectival (rentaishi)": "określenie rzeczownika",
    "noun or verb acting prenominally": "określenie rzeczownika",
    "adverb (fukushi)": "przysłówek",
    "adverb taking the 'to' particle": "przysłówek z と",
    "adverbial noun (fukushitekimeishi)": "rzeczownik",
    "noun (temporal) (jisoumeishi)": "rzeczownik",
    "noun, used as a suffix": "przyrostek",
    "noun, used as a prefix": "przedrostek",
    "proper noun": "nazwa własna",
    "expressions (phrases, clauses, etc.)": "wyrażenie",
    "interjection (kandoushi)": "wykrzyknik",
    "suffix": "przyrostek",
    "prefix": "przedrostek",
    "pronoun": "zaimek",
    PARTICLE: "partykuła",
    "conjunction": "spójnik",
    COUNTER: "klasyfikator",
    "numeric": "liczebnik",
    "auxiliary": "wyraz posiłkowy",
    "auxiliary verb": "czasownik posiłkowy",
    "copula": "łącznik",
    "suru verb - included": "czasownik z する",
}
VERB_LABEL = "czasownik"

TEXTBOOK_READINGS = {
    "三才": "さんさい",
    "眼": "め",
    "御飯": "ごはん",
    "御酒": "おさけ",
    "御手洗": "おてあらい",
    "貴女": "あなた",
    "一寸": "ちょっと",
    "捷い": "はやい",
    "傍": "そば",
    "遇う": "あう",
    "空ける": "あける",
    "空く": "あく",
    "脚": "あし",
    "良人": "おっと",
    "処": "ところ",
    "応え": "こたえ",
    "咽喉": "のど",
    "華": "はな",
    "歳": "とし",
    "街": "まち",
    "路": "みち",
    "圧す": "おす",
    "毀れる": "こわれる",
    "決る": "きまる",
    "終": "おわり",
    "謀る": "はかる",
}
