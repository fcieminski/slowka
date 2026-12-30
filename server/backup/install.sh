#!/bin/bash
set -euo pipefail
if [ $# -ne 2 ]; then
    echo "Użycie: ./server/backup/install.sh <użytkownik@serwer> <folder programu na serwerze>" >&2
    exit 2
fi
login="$1"
program="$2"

umask 077
cd "$(dirname "$0")"
folder="$HOME/Library/Application Support/Slowka Server"
key="$folder/key"
new_key="$folder/new-key"
backup="timeout 30m docker compose -f '$program/server/compose.yaml' exec -T slowka /opt/slowka/slowka-server backup --data /data"

mkdir -p "$folder"
rm -f "$new_key" "$new_key.pub"
ssh-keygen -q -t ed25519 -N "" -C slowka-backup -f "$new_key"
public_key="$(cat "$new_key.pub")"
echo "restrict,command=\"$backup\" $public_key" > "$new_key.pub"
ssh-copy-id -f -i "$new_key.pub" "$login" > /dev/null
mv "$new_key" "$key"
mv "$new_key.pub" "$key.pub"

{
    echo "Host server"
    ssh -G "$login" | grep -E "^(hostname|port|user) "
    echo "IdentityFile \"$key\""
    echo "IdentitiesOnly yes"
    echo "BatchMode yes"
    echo "RequestTTY no"
    echo "ConnectTimeout 30"
    echo "ServerAliveInterval 30"
} > "$folder/ssh-config"

exec ./schedule.sh "$PWD/download.sh"
