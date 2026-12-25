import re

from constants import ENGLISH, POLISH

NOUN = "rzeczownik"
ADJECTIVE = "przymiotnik"
VERB = "czasownik"
ADVERB = "przysłówek"
PRONOUN = "zaimek"
NUMERAL = "liczebnik"
PROPER_NOUN = "nazwa własna"
PROVERB = "przysłowie"

LABELS = {
    "rzeczownikowa": NOUN,
    "rzeczownik odczasownikowy": NOUN,
    "przymiotnikowa": ADJECTIVE,
    "przymiotnikowym": ADJECTIVE,
    "przysłówkowa": ADVERB,
    "przyimkowa": "przyimek",
    "partykułowa": "partykuła",
    "wykrzyknikowa": "wykrzyknik",
    "wykrzyknika": "wykrzyknik",
    "czasownika": VERB,
    "liczebnik główny": NUMERAL,
    "liczebnik porządkowy": NUMERAL,
    "liczebnikowa": NUMERAL,
    "zaimek osobowy": PRONOUN,
    "zaimek pytajny": PRONOUN,
    "zaimkowy": PRONOUN,
    "zaimka": PRONOUN,
    "pytajny": PRONOUN,
    "związek frazeologiczny": "fraza",
    "związek wyrazów": "fraza",
    "zwrot": "fraza",
    "wyrażenie": "fraza",
    "słowotwórczy": "cząstka słowa",
    "przyrostkowy": "przyrostek",
    "przedrostkowy": "przedrostek",
    "sentencja łacińska": "sentencja",
    "sentencja starogrecka": "sentencja",
}

ORIGIN_LABELS = {
    "diminutive": "zdrobnienie",
    "augmentative": "zgrubienie",
    "adjective": ADJECTIVE,
    "adverb": ADVERB,
    "variant": "wariant",
}

DECLENSIONS = {
    NOUN: NOUN,
    PROPER_NOUN: NOUN,
    ADJECTIVE: ADJECTIVE,
    VERB: VERB,
}

PRONOUN_PLACEHOLDERS = {
    "one's": "my your his her its our their".split(),
    "oneself": "myself yourself himself herself itself ourselves yourselves themselves".split(),
}

POLISH_COMPARATIVES = {
    "bardzo": "bardziej",
    "dobrze": "lepiej",
    "źle": "gorzej",
    "dużo": "więcej",
    "mało": "mniej",
    "często": "częściej",
    "rzadko": "rzadziej",
    "szybko": "szybciej",
    "wolno": "wolniej",
    "prędko": "prędzej",
    "długo": "dłużej",
    "krótko": "krócej",
    "wysoko": "wyżej",
    "nisko": "niżej",
    "daleko": "dalej",
    "blisko": "bliżej",
    "wcześnie": "wcześniej",
    "późno": "później",
    "łatwo": "łatwiej",
    "trudno": "trudniej",
    "głośno": "głośniej",
    "cicho": "ciszej",
    "mocno": "mocniej",
    "chętnie": "chętniej",
    "drogo": "drożej",
}

POLISH_FORMS = {
    "ty": "ciebie cię tobie tobą",
    "on": "jemu niego niemu",
    "ona": "jej niej",
    "wy": "wami",
    "mój": "mojego mojemu moim moja mojej moją moje moi moich moimi mego memu mym ma mej mą me mych mymi",
    "twój": "twojego twojemu twoim twoja twojej twoją twoje twoi twoich twoimi twego twemu twym twa twej twą twe twych twymi",
    "swój": "swojego swojemu swoim swoja swojej swoją swoje swoi swoich swoimi swego swemu swym swa swej swą swe swych swymi",
    "nasz": "naszego naszemu naszym nasza naszej naszą nasze nasi naszych naszymi",
    "wasz": "waszego waszemu waszym wasza waszej waszą wasze wasi waszych waszymi",
    "ten": "tego temu tym ta tej tę tą te ci tych tymi",
    "tamten": "tamtego tamtemu tamtym tamta tamtej tamtą tamto tamte tamci tamtych tamtymi",
    "żaden": "żadnego żadnemu żadnym żadna żadnej żadną żadne żadni żadnych żadnymi",
    "jakiś": "jakiegoś jakiemuś jakimś jakaś jakiejś jakąś jakieś jacyś jakichś jakimiś",
    "sam": "samego samemu samym sama samej samą samo same sami samych samymi",
    "jeden": "jednego jednemu jednym jedna jednej jedną jedno jedne jedni jednych jednymi",
    "czyj": "czyjego czyjemu czyim czyja czyjej czyją czyje czyi czyich czyimi",
    "nikt": "nikogo nikomu nikim",
    "coś": "czegoś czemuś czymś",
    "dwa": "dwie dwaj dwóch dwu dwóm dwoma",
    "trzy": "trzej trzech trzem trzema",
    "cztery": "czterej czterech czterem czterema",
    "pięć": "pięciu pięcioma",
    "sześć": "sześciu sześcioma",
    "siedem": "siedmiu siedmioma",
    "osiem": "ośmiu ośmioma",
    "dziewięć": "dziewięciu dziewięcioma",
    "dziesięć": "dziesięciu dziesięcioma",
    "dwanaście": "dwunastu",
    "kilkanaście": "kilkunastu",
    "dwadzieścia": "dwudziestu",
    "trzydzieści": "trzydziestu",
    "czterdzieści": "czterdziestu",
    "pięćdziesiąt": "pięćdziesięciu",
    "kilkadziesiąt": "kilkudziesięciu",
    "sto": "stu",
    "wiele": "wielu wieloma",
    "ile": "ilu iloma",
    "tyle": "tylu tyloma",
    **{adverb: f"{comparative} naj{comparative}" for adverb, comparative in POLISH_COMPARATIVES.items()},
}

GRAMMAR_WORDS = set(
    """
lp lm lmn mn ż m n r c b d ms w i a o l oraz lub do z ter os osoba osoby pierwsza druga trzecia pierwszej drugiej trzeciej
ii iii poj mnogiej mnoga pojedynczej pojedyncza liczba liczby liczbie sg pl sing
czas czasu czasy cz przesz przysz przeszły przeszłego teraźniejszy teraźniejszego przyszły przyszłego prosty prostego
złożonego literacki literackiego dokonany dokonanego niedokonany niedokonanego zaprzeszłego
tryb trybu oznajmujący oznajmującego rozkazujący rozkazującego rozk łączący łączącego łącznego przypuszczającego
warunkowy warunkowego subjonctif indicatif conditionnel simple présent imparfait
imiesłów imiesłowu imiesł ims bierny biernego czynny czynnego przymiotnikowy przymiotnikowego przysłówkowy współczesny
uprzedni zaprzeczony bezokolicznik bezokolicznika strona strony czynna czynnej bierna biernej medialno
forma formy form skrócona ściągnięta dawna krótka odmieniona określona nieokreślona określonej osobowa bezosobowa
deklinacyjna fleksyjna apokopatyczna żeńska męska nijaka dzierżawcza dzierżawczej nieregularna słaba mocna
rodzaj rodzaju rodz nijaki nijakiego żeński żeńskiego męski męskiego męskoosobowy niemęskoosobowy mos nmos męskoosobowa
stopień stopnia st wyższy wyższego najwyższy najwyższego gradus comparativus superlativus
rzecz odczas odprzym char gw aspekt
infinitivus praesentis praes perfecti supinum participium passivi activi activum passivum gerundium indicativus act per ind
nom acc voc abl gen dat ablativus akk nominativ
""".split()
)

LINK_WORDS = "od|czasownika|przymiotnika|przysłówka|rzeczownika|zaimka|liczebnika|imiesłowu"
REFERENCE = re.compile(
    rf"^(?P<description>.*?)(?:(?<!\w)(?:{LINK_WORDS})(?!\w)|zob\.|→):?\s*"
    rf"(?:(?:(?:{LINK_WORDS})(?!\w)|zob\.|→):?\s*)*(?:to\s+)?(?P<target>[^→;]+)(?:→\s*(?P<meaning>.*))?"
)
SIMPLIFIED_CHINESE = re.compile(r"^zobacz ekwiwalent w piśmie uproszczonym:\s*(?P<target>\S+)")
SEE_WITH_MEANING = re.compile(r"^zob\. (?P<target>[^()→]+)\((?P<meaning>.+)\)$")
REFERENCE_PATTERNS = (SIMPLIFIED_CHINESE, SEE_WITH_MEANING, REFERENCE)
TARGET_SEPARATOR = re.compile(r",| lub | oraz | / ")
VARIANT = re.compile(r"^(?:zob\.|→|aspekt )")
COMPARISON = re.compile(r"stopień (?:naj)?wyższy od:? (?P<target>\w+)")
ORIGIN = re.compile(r"^\W*od\b")
PARENTHESES = re.compile(r"\([^)]*\)")
PARENTHESES_OR_ACCENT = re.compile(r"\([^)]*\)|\u0301")
LETTERS = re.compile(r"[^\W\d_]+")
WORD = re.compile(r"\w+")

FORM_SEPARATOR = re.compile(r"\n| / | lub ")
FORM_NOTE = re.compile(r"\([^)]*\)|\w+\.(?=\s)")
DESCRIPTIVE_TAGS = {"transliteration", "transcription"}
UNLIKELY_FORM_TAGS = ({"potential", "rare", "first-person"}, {"potential", "rare", "second-person"})
PARTICIPLE_TAG = "participle"
FORM_TAGS = {
    "form-of",
    PARTICIPLE_TAG,
    "imperative",
    "nominative",
    "genitive",
    "dative",
    "accusative",
    "instrumental",
    "locative",
    "vocative",
}
INFLECTION_TAGS = ("masculine", "feminine", "neuter", "perfective", "imperfective")

REFLEXIVE_PRONOUN = "się"
REFLEXIVE_ENDING = f" {REFLEXIVE_PRONOUN}"
ADJECTIVE_ENDINGS = "y ego emu ym ej ą e ych ymi".split()
DECLINED_LIKE_ADJECTIVE = re.compile(r"..[^aeouy][yi]$")

JAPANESE_READING = re.compile(
    r"^(?:\S+ ?\()?(?P<reading>[ぁ-ゖァ-ヺー.・]+)(?:, [a-z ]+)?\)? ?[→-] ?(?P<sense>.+)$"
)
SYLLABLE_SEPARATOR = re.compile("[.・]")

HEADWORD = "headword"
FORM = "form"
DERIVED_FORM = "derived form"
RANK_WEIGHTS = {
    POLISH: {HEADWORD: 1280, FORM: 40, DERIVED_FORM: 10},
    ENGLISH: {HEADWORD: 40, FORM: 30, DERIVED_FORM: 10},
}
OTHER_RANK_WEIGHTS = {HEADWORD: 40, FORM: 10, DERIVED_FORM: 10}
AFTER_MAZUREK = (2,)
