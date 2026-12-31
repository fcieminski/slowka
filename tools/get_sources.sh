#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

get() {
    mkdir -p "$(dirname "source-data/$1")"
    curl --fail --silent --show-error --location --retry 3 --output "source-data/$1.unfinished" "$2"
    mv "source-data/$1.unfinished" "source-data/$1"
}

get wiktionary/raw-wiktextract-data.jsonl.gz https://kaikki.org/plwiktionary/raw-wiktextract-data.jsonl.gz
for name in spa ita ukr swe nld tur; do
    get "unimorph/$name" "https://raw.githubusercontent.com/unimorph/$name/master/$name"
done
for language in es it sv nl tr; do
    get "wikdict/$language-pl.sqlite3" "https://download.wikdict.com/dictionaries/sqlite/2/$language-pl.sqlite3"
done
