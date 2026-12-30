#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
APP=https://github.com/fcieminski/slowka/releases/download/v1.0/Slowka-1.0.zip

folder="$(mktemp -d)"
trap 'rm -rf "$folder"' EXIT
curl --fail --silent --show-error --location --retry 3 --output "$folder/app.zip" "$APP"
unzip -q -j "$folder/app.zip" "*/dictionaries.sqlite" -d Resources
