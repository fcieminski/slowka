import math
import re
import unicodedata

from constants import MAX_SHOWN_ERRORS


def require_percent(total, wrong, percent):
    correct = total - len(wrong)
    threshold = math.ceil(total * percent / 100)
    errors = f", errors: {wrong[:MAX_SHOWN_ERRORS]}" if wrong else ""
    summary = f"{correct} of {total} (threshold {threshold}){errors}"
    assert correct >= threshold, summary
    return summary


def without_spaces(text):
    return re.sub(r"\s", "", unicodedata.normalize("NFKC", text))


def percent_of_wrong_characters(expected, actual):
    expected = without_spaces(expected)
    actual = without_spaces(actual)
    return 100 * edit_distance(expected, actual) / max(len(expected), 1)


def edit_distance(first, second):
    distances = list(range(len(second) + 1))
    for row, first_character in enumerate(first, 1):
        previous = distances
        distances = [row]
        for column, second_character in enumerate(second, 1):
            replaced = previous[column - 1] + (first_character != second_character)
            distances.append(min(previous[column] + 1, distances[-1] + 1, replaced))
    return distances[-1]
