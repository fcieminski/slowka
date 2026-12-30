#!/bin/bash
set -euo pipefail
if [ $# -ne 2 ]; then
    echo "Użycie: ./server/alwaysdata/restore.sh <konto> <plik kopii>" >&2
    exit 2
fi
account="$1"
copy="$2"
UNKNOWN_HOST=6

tar -tzf "$copy" ./accounts.sqlite > /dev/null
answer="$(curl --silent --show-error "https://$account.alwaysdata.net/api/site")" || [ $? -eq "$UNKNOWN_HOST" ]
if [[ "$answer" == *isRegistrationOpen* ]]; then
    echo "Strona jeszcze działa. Najpierw usuń ją w panelu alwaysdata, w Web > Sites." >&2
    exit 1
fi
ssh "$account@ssh-$account.alwaysdata.net" "$(cat "$(dirname "$0")/unpack-data.sh")" < "$copy"
echo "Kopia jest wczytana. Teraz ustaw stronę w panelu alwaysdata według punktów 5 i 6 instrukcji."
