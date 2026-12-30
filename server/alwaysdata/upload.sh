#!/bin/bash
set -euo pipefail
if [ $# -ne 3 ]; then
    echo "Użycie: ./server/alwaysdata/upload.sh <konto> <imię i nazwisko> <adres do kontaktu>" >&2
    exit 2
fi
account="$1"
operator="$2"
contact="$3"
website="https://$account.alwaysdata.net"
PROGRAM_SOURCES=(
    ../../Package.swift ../../Sources ../../Resources/dictionaries.sqlite
    ../Dockerfile ../Package.swift ../Package.resolved ../Sources ../japanese start
)

umask 077
cd "$(dirname "$0")"
tar -tf program.tar program/start > /dev/null
changed="$(find "${PROGRAM_SOURCES[@]}" -type f -newer program.tar ! -name .DS_Store ! -path "*/__pycache__/*")"
if [ -n "$changed" ]; then
    echo "Te pliki zmieniły się po zbudowaniu paczki:" >&2
    echo "$changed" >&2
    echo "Zbuduj ją jeszcze raz: ./server/alwaysdata/build.sh" >&2
    exit 1
fi
folder="$HOME/Library/Application Support/Slowka Server"
key="$folder/management-key"

mkdir -p "$folder"
if ! grep -qsE "^Authorization: Bearer [0-9a-f]{64}$" "$key"; then
    secret="$(openssl rand -hex 32)"
    echo "Authorization: Bearer $secret" > "$key"
fi
key_hash="$(awk '{ printf "%s", $3 }' "$key" | shasum -a 256 | cut -d " " -f 1)"

upload="$(mktemp -d)"
trap 'rm -rf "$upload"' EXIT
{
    printf "SLOWKA_ADDRESS=%q\n" "$website"
    printf "SLOWKA_OPERATOR=%q\n" "$operator"
    printf "SLOWKA_CONTACT=%q\n" "$contact"
    printf "SLOWKA_MANAGEMENT_KEY_HASH=%q\n" "$key_hash"
} > "$upload/settings"

tar --no-xattrs -czf "$upload/package.tar.gz" -C "$upload" settings "@$PWD/program.tar"
ssh "$account@ssh-$account.alwaysdata.net" "$(cat unpack.sh)" < "$upload/package.tar.gz"

echo "$website" > "$folder/website"
cp ask-server.sh "$folder/"
echo "Program jest na serwerze. Teraz w panelu alwaysdata, w Web > Sites:"
echo "- za pierwszym razem ustaw stronę według instrukcji. W polu Command wpisz:"
echo "  /home/$account/slowka/program/start"
echo "- przy każdej następnej wersji kliknij Restart."
