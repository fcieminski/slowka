#!/bin/bash
set -euo pipefail
if [ $# -ne 2 ]; then
    echo "Użycie: ./server/alwaysdata/manage.sh code|sign-out <adres e-mail>" >&2
    exit 2
fi
exec "$HOME/Library/Application Support/Slowka Server/ask-server.sh" "$1" --data-urlencode "email=$2"
