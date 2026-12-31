#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

check_format() {
    if xcrun swift-format lint -r --configuration .swift-format Package.swift Sources Tests acceptance tools 2>&1 |
        grep -v "\[LineLength\]"; then
        echo "Run: xcrun swift-format format -i -r --configuration .swift-format Package.swift Sources Tests acceptance tools" >&2
        exit 1
    fi
}

[ -d libraries/lame ] || tools/get_lame.sh
rm -f Resources/dictionary-catalog.sqlite
xcrun swift run -c release build-dictionaries

if [ $# -eq 0 ]; then
    check_format
    xcrun swift test
fi
python3 acceptance/run.py "$@"
