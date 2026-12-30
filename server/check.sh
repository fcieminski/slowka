#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

if xcrun swift-format lint -r --configuration ../.swift-format Package.swift Sources Tests 2>&1 | grep -v "\[LineLength\]"; then
    echo "Run: xcrun swift-format format -i -r --configuration ../.swift-format Package.swift Sources Tests" >&2
    exit 1
fi
xcrun swift test
node --test 'Tests/*/*.test.mjs'
