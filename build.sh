#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

if lsof -t Kotobako.app/Contents/MacOS/Slowka >/dev/null 2>&1; then
    echo "Kotobako is running from this folder. Quit it before building." >&2
    exit 1
fi

[ -d libraries/lame ] || tools/get_lame.sh
xcrun swift run -c release build-dictionaries

xcrun swift build -c release --product Slowka
products=$(xcrun swift build -c release --show-bin-path)
app=.build/Kotobako.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/dictionaries"
xcrun strip -S -o "$app/Contents/MacOS/Slowka" "$products/Slowka"
cp Resources/Info.plist "$app/Contents/"
cp Resources/Slowka.icns "$app/Contents/Resources/"
cp Resources/dictionaries/{en,ja,pl}.sqlite "$app/Contents/Resources/dictionaries/"
cp Resources/dictionary-catalog.sqlite "$app/Contents/Resources/"
cp libraries/lame/COPYING "$app/Contents/Resources/LAME-LICENSE.txt"
tools/sign.sh "$app" pl.filip.slowka
rm -rf Kotobako.app
mv "$app" Kotobako.app
echo "Ready: $PWD/Kotobako.app"
