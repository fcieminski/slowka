import re
import statistics
from concurrent.futures import ThreadPoolExecutor

from command_line import CommandFailed, load, slowka_results, word_in
from constants import (
    CHECKED_CHARACTER_STEP,
    IMAGE_FOLDER,
    JAPANESE,
    MAX_PERCENT,
    REQUIRED_PERCENT,
    TALL_PAGE_IMAGE,
    TALL_PAGE_LINES,
    THREADS,
    WORKSHEET_IMAGE,
)
from measuring import percent_of_wrong_characters, require_percent, without_spaces


def clean_images():
    results = read_group("clean")
    characters = require_readable(results, MAX_PERCENT.WRONG_CHARACTERS_IN_CLEAN_IMAGE)
    return f"{characters}; word under the point {words_under_characters(results)}"


def furigana():
    return require_readable(read_group("furigana"), MAX_PERCENT.WRONG_CHARACTERS_WITH_FURIGANA)


def no_furigana():
    return require_readable(read_group("no-furigana"), MAX_PERCENT.WRONG_CHARACTERS_WITHOUT_FURIGANA)


def columns():
    errors = wrong_characters(read_group("columns"))
    limit = MAX_PERCENT.WRONG_CHARACTERS_IN_COLUMNS
    wrong = [f"{file} {percent:.0f}%" for file, percent in errors.items() if percent > limit]
    return require_percent(len(errors), wrong, REQUIRED_PERCENT.COLUMN_IMAGES)


def single_kanji():
    pairs = [(image["expected"], without_spaces(page["text"])) for image, page in read_group("kanji")]
    wrong = [(expected, actual) for expected, actual in pairs if expected != actual]
    return require_percent(len(pairs), wrong, REQUIRED_PERCENT.SINGLE_KANJI)


def worksheet_scan():
    phrases = load("worksheet.json")
    text = without_spaces(read_image(WORKSHEET_IMAGE)["text"])
    wrong = [phrase for phrase in phrases if phrase not in text]
    return require_percent(len(phrases), wrong, REQUIRED_PERCENT.WORKSHEET_PHRASES)


def difficult_pages():
    words = words_with_sentences("pages.json", str)
    return f"words with their sentences {words}; lines of a long capture {lines_of_tall_page()}"


def mixed_lines():
    return f"words with their sentences {words_with_sentences('mixed-lines.json', without_spaces_and_number)}"


def read_group(group):
    images = [image for image in load("images.json") if image["group"] == group]
    first, *others = [image["file"] for image in images]
    return list(zip(images, [read_if_possible(first), *in_parallel(read_if_possible, others)]))


def in_parallel(function, items):
    with ThreadPoolExecutor(THREADS) as pool:
        return list(pool.map(function, items))


def read_if_possible(file):
    try:
        return read_image(file)
    except CommandFailed:
        return {"text": "", "frames": []}


def read_image(file):
    return slowka_results("image", IMAGE_FOLDER / file)[0]


def words_at(file, points):
    joined = ";".join(f"{x},{y}" for x, y in points)
    return [word_in(result) for result in slowka_results("image", IMAGE_FOLDER / file, "--points", joined)]


def wrong_characters(results):
    return {image["file"]: percent_of_wrong_characters(image["expected"], page["text"]) for image, page in results}


def require_readable(results, max_percent):
    errors = wrong_characters(results)
    wrong = {file: f"{percent:.1f}%" for file, percent in errors.items() if percent > max_percent}
    assert not wrong, f"above {max_percent}%: {wrong}"
    average = statistics.mean(errors.values())
    return f"{len(errors)} images, {average:.2f}% wrong characters on average, the worst {max(errors.values()):.1f}%"


def words_under_characters(results):
    selections = [selection for found in in_parallel(select_characters, results) for selection in found]
    wrong = [(file, character, selected) for file, character, selected, is_right in selections if not is_right]
    return require_percent(len(selections), wrong, REQUIRED_PERCENT.WORDS_UNDER_POINTS)


def select_characters(result):
    image, page = result
    text = page["text"]
    letters = [index for index, frame in enumerate(page["frames"]) if frame and text[index].isalpha()]
    indexes = letters[::CHECKED_CHARACTER_STEP]
    is_whole_word = is_part_of_japanese_word if image["language"] == JAPANESE else is_word_between_spaces
    words = words_at(image["file"], [center(page["frames"][index]) for index in indexes])
    selections = []
    for index, word in zip(indexes, words):
        selected = word.get("surface", "")
        selections.append((image["file"], text[index], selected, is_whole_word(text, index, selected)))
    return selections


def center(frame):
    return frame["x"] + frame["width"] / 2, frame["y"] + frame["height"] / 2


def is_part_of_japanese_word(text, index, selected):
    surroundings = text[max(0, index - len(selected)) : index + len(selected)]
    return text[index] in selected and selected in surroundings


def is_word_between_spaces(text, index, selected):
    beginning = re.search(r"[\w'’-]*$", text[:index])[0]
    end = re.match(r"[\w'’-]*", text[index:])[0]
    return selected == (beginning + end).strip("-'’")


def words_with_sentences(file, normalized):
    pages = load(file)
    wrong = [error for errors in in_parallel(lambda page: wrong_words(page, normalized), pages) for error in errors]
    return require_percent(sum(len(page["words"]) for page in pages), wrong, REQUIRED_PERCENT.ALL)


def wrong_words(page, normalized):
    expected_words = page["words"]
    words = words_at(page["file"], [(word["x"], word["y"]) for word in expected_words])
    return [
        (page["file"], expected["headword"], word.get("headword"), word.get("sentence"))
        for expected, word in zip(expected_words, words)
        if expected["headword"] != word.get("headword")
        or normalized(word.get("sentence", "")) not in map(normalized, accepted_sentences(expected))
    ]


def accepted_sentences(expected):
    return [expected["sentence"], *expected.get("other_sentences", [])]


def without_spaces_and_number(sentence):
    return re.sub(r"^\d\.", "", without_spaces(sentence))


def lines_of_tall_page():
    numbers = re.findall(r"番号(\d+)の記事", read_image(TALL_PAGE_IMAGE)["text"])
    missing = sorted(set(range(1, TALL_PAGE_LINES + 1)).difference(map(int, numbers)))
    return require_percent(TALL_PAGE_LINES, missing, REQUIRED_PERCENT.LINES_OF_TALL_PAGE)
