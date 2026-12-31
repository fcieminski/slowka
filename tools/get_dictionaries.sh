#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP=https://github.com/fcieminski/slowka/releases/download/v1.1/Kotobako-1.1.zip
MIN_DICTIONARIES=95

folder="$(mktemp -d)"
trap 'rm -rf "$folder"' EXIT
curl --fail --silent --show-error --location --retry 3 --output "$folder/app.zip" "$APP"
unzip -q -j "$folder/app.zip" "*/dictionaries/*.sqlite" -d "$folder/from-app"
tools/get_sources.sh

docker build --build-context sources=source-data --file server/Dockerfile --target dictionaries --output "$folder/built" .
cp "$folder/from-app/"*.sqlite "$folder/built/dictionaries/"
count=$(find "$folder/built/dictionaries" -name "*.sqlite" | wc -l)
if [ "$count" -lt "$MIN_DICTIONARIES" ]; then
    echo "Only $count dictionaries came out, so the previous ones stay. The downloaded Wiktionary is not complete." >&2
    exit 1
fi

mkdir -p Resources
rm -rf Resources/dictionaries
mv "$folder/built/dictionaries" "$folder/built/dictionary-catalog.sqlite" Resources/
