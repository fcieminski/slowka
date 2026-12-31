import json
import subprocess
import sys
from pathlib import Path

from constants import COMMAND_LINE_TOOL, DATA_FOLDER, DICTIONARIES, MAX_SHOWN_OUTPUT, ROOT, TEST_DATA_FOLDER


class CommandFailed(Exception):
    pass


class MissingProgram(Exception):
    pass


def load(name):
    return json.loads((DATA_FOLDER / name).read_text(encoding="utf-8"))


def run(*command, text_input=None, folder=ROOT):
    command = [str(part) for part in command]
    result = subprocess.run(command, input=text_input, capture_output=True, text=True, cwd=folder)
    if result.returncode:
        output = (result.stderr or result.stdout).strip()[-MAX_SHOWN_OUTPUT:]
        raise CommandFailed(f"{Path(command[0]).name} {command[1:]}: {output}")
    return result.stdout


def build_command_line_tool():
    try:
        run("xcrun", "swift", "build", "-c", "release", "--product", COMMAND_LINE_TOOL.name)
    except CommandFailed as error:
        sys.exit(str(error))


def slowka(*arguments, data=TEST_DATA_FOLDER, text_input=None):
    return run(COMMAND_LINE_TOOL, "--dictionaries", DICTIONARIES, "--data", data, *arguments, text_input=text_input)


def slowka_results(*arguments, **options):
    return [json.loads(line) for line in slowka(*arguments, **options).splitlines()]


def capture(texts, sentences=None):
    pairs = zip(texts, sentences or [""] * len(texts))
    return slowka_results("words", text_input="".join(f"{text}\t{sentence}\n" for text, sentence in pairs))


def capture_words(texts, sentences=None):
    return [word_in(result) for result in capture(texts, sentences)]


def word_in(result):
    return result.get("word") or {}
