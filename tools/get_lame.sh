#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

lame=$(brew --prefix lame) || lame=
if [ ! -f "$lame/lib/libmp3lame.a" ]; then
    echo "LAME is missing. Install it with: brew install lame" >&2
    exit 1
fi

unfinished=libraries/lame.unfinished
rm -rf "$unfinished"
mkdir -p "$unfinished"
cp "$lame/lib/libmp3lame.a" "$lame/include/lame/lame.h" "$lame/COPYING" "$unfinished/"
rm -rf libraries/lame
mv "$unfinished" libraries/lame
