#!/bin/bash
set -euo pipefail
if [ $# -ne 1 ]; then
    echo "Użycie: ./server/alwaysdata/deploy.sh <konto>" >&2
    exit 2
fi
account="$1"
ATTEMPTS=60
SECONDS_BETWEEN_ATTEMPTS=5

cd "$(dirname "$0")"
source program-sources.sh
version="$(git rev-parse HEAD)"

running_version() {
    curl --silent --max-time 30 --retry 3 "https://$account.alwaysdata.net/api/site" | sed -n 's/.*"version":"\([0-9a-f]*\)".*/\1/p'
}

if git diff --quiet "$(running_version)" HEAD -- "${PROGRAM_SOURCES[@]}" 2> /dev/null; then
    echo "Strona ma już ten program."
    exit
fi

SLOWKA_VERSION="$version" ./build.sh
gzip --fast < program.tar | ssh -o BatchMode=yes "$account@ssh-$account.alwaysdata.net" "sh slowka/unpack.sh"

for ((attempt = 0; attempt < ATTEMPTS; attempt++)); do
    if [ "$(running_version)" = "$version" ]; then
        echo "Strona działa w nowej wersji."
        exit
    fi
    sleep "$SECONDS_BETWEEN_ATTEMPTS"
done
echo "Program jest na serwerze, ale strona nie przeszła na nową wersję. Zajrzyj do panelu alwaysdata, do Web > Sites > Logs." >&2
exit 1
