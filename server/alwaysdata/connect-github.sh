#!/bin/bash
set -euo pipefail
if [ $# -ne 1 ]; then
    echo "Użycie: ./server/alwaysdata/connect-github.sh <konto>" >&2
    exit 2
fi
account="$1"
server="ssh-$account.alwaysdata.net"
KEY_NAME=slowka-github
CONNECTION_FAILED=255

umask 077
cd "$(dirname "$0")"
folder="$(mktemp -d)"
trap 'rm -rf "$folder"' EXIT
key="$folder/key"

gh secret list > /dev/null
ssh-keygen -q -t ed25519 -N "" -C "$KEY_NAME" -f "$key"
allowed_key="restrict,command=\"sh slowka/unpack.sh\" $(cat "$key.pub")"
ssh "$account@$server" "
    set -e
    umask 077
    mkdir -p .ssh slowka
    cat > slowka/unpack.sh
    echo >> .ssh/authorized_keys
    sed -i '/^\$/d; / $KEY_NAME\$/d' .ssh/authorized_keys
    echo '$allowed_key' >> .ssh/authorized_keys
" < unpack.sh

status=0
ssh -i "$key" -o IdentitiesOnly=yes -o BatchMode=yes "$account@$server" < /dev/null 2> /dev/null || status=$?
if [ "$status" -eq "$CONNECTION_FAILED" ]; then
    echo "Serwer nie przyjął nowego klucza, więc GitHub nie jest połączony." >&2
    exit 1
fi

gh secret set ALWAYSDATA_SSH_KEY < "$key"
ssh-keygen -F "$server" | grep -v "^#" | gh secret set ALWAYSDATA_KNOWN_HOSTS
gh secret set ALWAYSDATA_ACCOUNT --body "$account"
echo "Gotowe. Od teraz każdy push do main, który zmienia program strony, wyśle go na alwaysdata."
