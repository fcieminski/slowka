#!/bin/bash
set -euo pipefail
package="$1"
export IP=127.0.0.1 PORT=8100

cd "$(mktemp -d)"
cp -r "$package/program" .
mkdir data
version="$(cat program/version)"

ask_for_site() {
    exec 3<> "/dev/tcp/$IP/$PORT"
    printf 'GET /api/site HTTP/1.1\r\nHost: slowka.example.pl\r\nConnection: close\r\n\r\n' >&3
    cat <&3
}

cat > settings <<'END'
SLOWKA_ADDRESS=https://slowka.example.pl
SLOWKA_OPERATOR="Ala Nowak"
SLOWKA_CONTACT=kontakt@example.pl
END
program/start &
server=$!

echo "Waiting for the program to answer"
until (ask_for_site) 2> /dev/null | grep -qF "\"version\":\"$version\""; do
    kill -0 "$server"
    sleep 1
done
test -e data/accounts.sqlite

echo "Waiting for the program to stop after it is replaced"
mv program old
mkdir program
wait "$server"
