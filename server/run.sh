#!/bin/bash
set -euo pipefail
folder="$(cd "$(dirname "$0")" && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
build=(xcrun swift build --package-path "$folder" -c release)

"${build[@]}" --product slowka-server >&2
exec "$("${build[@]}" --show-bin-path)/slowka-server" \
    --data "$folder/data" --dictionary "$folder/../Resources/dictionaries.sqlite" "$@"
