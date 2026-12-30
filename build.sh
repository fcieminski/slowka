#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

if lsof -t Słówka.app/Contents/MacOS/Slowka >/dev/null 2>&1; then
    echo "Słówka is running from this folder. Quit it before building." >&2
    exit 1
fi

[ -d libraries/lame ] || tools/get_lame.sh
python3 -I tools/dictionary

xcrun swift build -c release --product Slowka
products=$(xcrun swift build -c release --show-bin-path)
app=.build/Słówka.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
xcrun strip -S -o "$app/Contents/MacOS/Slowka" "$products/Slowka"
cp Resources/Info.plist "$app/Contents/"
cp Resources/Slowka.icns Resources/dictionaries.sqlite "$app/Contents/Resources/"
cp libraries/lame/COPYING "$app/Contents/Resources/LAME-LICENSE.txt"
tools/sign.sh "$app" pl.filip.slowka
rm -rf Słówka.app
mv "$app" Słówka.app
echo "Ready: $PWD/Słówka.app"
