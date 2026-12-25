import json
import os
import re
import signal
import subprocess
import tempfile
import time

from command_line import run
from constants import (
    APP,
    APP_PROCESS,
    APP_PROGRAM,
    APP_START_SECONDS,
    BUILD_SCRIPT,
    MAX_SERVICE_SECONDS,
    NETWORK_SYMBOLS,
    ROOT,
    SERVICE_CALLER,
    SERVICE_WORDS,
)


def signing():
    requirements = [signing_requirement_of_new_build() for _ in range(2)]
    assert requirements[0] == requirements[1] and "certificate leaf" in requirements[0], requirements
    return requirements[0].strip()


def service():
    assert not running_apps(), "quit Słówka first"
    build_app_if_outdated()
    with tempfile.TemporaryDirectory() as folder:
        run("open", "-g", "-n", "--env", f"SLOWKA_DATA={folder}", APP)
        try:
            time.sleep(APP_START_SECONDS)
            result = json.loads(run("xcrun", "swift", SERVICE_CALLER, folder, *SERVICE_WORDS))
        finally:
            for process in running_apps():
                os.kill(process, signal.SIGTERM)
    assert result["saved"] and result["seconds"] <= MAX_SERVICE_SECONDS and not result["frontChanged"], result
    return (
        f"{len(SERVICE_WORDS)} words saved, the slowest after {result['seconds']:.2f} s, "
        "the app in front did not change"
    )


def offline():
    build_app_if_outdated()
    found = re.findall(rf".*(?:{NETWORK_SYMBOLS}).*", run("nm", "-u", APP_PROGRAM), re.MULTILINE)
    assert not found, found
    return "no network calls"


def signing_requirement_of_new_build():
    run(BUILD_SCRIPT)
    run("codesign", "--verify", "--strict", APP)
    return run("codesign", "-d", "-r-", APP)


def build_app_if_outdated():
    sources = [path for folder in ("Sources", "Resources") for path in (ROOT / folder).rglob("*") if path.is_file()]
    newest_source = max(path.stat().st_mtime for path in sources)
    if not APP_PROGRAM.exists() or APP_PROGRAM.stat().st_mtime < newest_source:
        run(BUILD_SCRIPT)


def running_apps():
    result = subprocess.run(["pgrep", "-x", APP_PROCESS], capture_output=True, text=True)
    return [int(process) for process in result.stdout.split()]
