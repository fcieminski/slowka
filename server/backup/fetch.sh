#!/bin/bash
set -euo pipefail
umask 077

folder="$HOME/Library/Application Support/Slowka Server"
copies="$folder/backups"
today="$copies/slowka-$(date +%F).tar.gz"
failing="$folder/failing"

mkdir -p "$copies"
tmutil addexclusion "$copies"
find "$copies" \( -name "slowka-*.tar.gz" -o -name "unfinished.*" \) -mtime +22 -delete
if [ $# -eq 0 ] && [ -e "$today" ]; then exit; fi

unfinished="$(mktemp "$copies/unfinished.XXXXXX")"
trap 'rm -f "$unfinished"' EXIT

if "$folder/download.sh" > "$unfinished" && tar -tzf "$unfinished" ./accounts.sqlite > /dev/null; then
    mv "$unfinished" "$today"
    rm -f "$failing"
    exit
fi

grep -ao '"message":"[^"]*"' "$unfinished" >&2 || true
if [ ! -e "$failing" ]; then touch "$failing"; fi
if [ -n "$(find "$failing" -mtime +0)" ]; then
    if osascript "$folder/warning.applescript"; then touch "$failing"; fi
fi
exit 1
