#!/bin/bash
set -euo pipefail
download="$1"

umask 077
cd "$(dirname "$0")"
folder="$HOME/Library/Application Support/Slowka Server"
agents="$HOME/Library/LaunchAgents"

mkdir -p "$folder" "$agents"
cp fetch.sh warning.applescript "$folder/"
cp "$download" "$folder/download.sh"
"$folder/fetch.sh" now

cp launch-agent.plist "$agents/pl.filip.slowka.server-backup.plist"
launchctl bootout "gui/$UID/pl.filip.slowka.server-backup" 2> /dev/null || true
launchctl bootstrap "gui/$UID" "$agents/pl.filip.slowka.server-backup.plist"
echo "Dzisiejsza kopia jest w folderze: $folder/backups"
