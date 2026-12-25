#!/bin/bash
set -euo pipefail
app=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
identifier=$2

cd "$(dirname "$0")/.."
mkdir -p signing
cd signing
fingerprint=$(../tools/certificate.sh)
keychain="$PWD/slowka.keychain-db"
export HOME="$PWD/home"
mkdir -p "$HOME/Library/Preferences"
security list-keychains -d user -s "$keychain"
security unlock-keychain -p "$(cat password.txt)" "$keychain"
codesign --force --options runtime --timestamp=none --keychain "$keychain" \
    --sign "$fingerprint" --identifier "$identifier" "$app"
codesign --verify --strict "$app"
