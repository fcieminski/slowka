#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../signing"
KEYCHAIN="$PWD/slowka.keychain-db"
CERTIFICATE_NAME="Slowka (podpis lokalny)"
VALID_DAYS=7300

create_keychain() {
    umask 077
    unfinished=$(mktemp -d "$PWD/unfinished.XXXXXX")
    trap 'rm -rf "$unfinished"' EXIT
    rm -f "$KEYCHAIN"

    cat > "$unfinished/certificate.cnf" <<END
[req]
distinguished_name = name
x509_extensions = extensions
prompt = no

[name]
CN = $CERTIFICATE_NAME

[extensions]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
END
    /usr/bin/openssl rand -hex 24 > "$unfinished/password.txt"
    /usr/bin/openssl req -x509 -newkey rsa:2048 -sha256 -days "$VALID_DAYS" -nodes \
        -config "$unfinished/certificate.cnf" -keyout "$unfinished/key.pem" -out "$unfinished/certificate.pem"
    /usr/bin/openssl pkcs12 -export -inkey "$unfinished/key.pem" -in "$unfinished/certificate.pem" \
        -out "$unfinished/certificate.p12" -passout "file:$unfinished/password.txt"

    password=$(cat "$unfinished/password.txt")
    security create-keychain -p "$password" "$KEYCHAIN"
    security set-keychain-settings "$KEYCHAIN"
    security unlock-keychain -p "$password" "$KEYCHAIN"
    security import "$unfinished/certificate.p12" -k "$KEYCHAIN" -P "$password" -T /usr/bin/codesign >/dev/null
    security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$KEYCHAIN" >/dev/null
    mv "$unfinished/password.txt" password.txt
}

if [ ! -f "$KEYCHAIN" ] || [ ! -f password.txt ]; then
    create_keychain
fi
security unlock-keychain -p "$(cat password.txt)" "$KEYCHAIN"
security find-certificate -c "$CERTIFICATE_NAME" -Z "$KEYCHAIN" | awk '/SHA-1/ {print $NF}'
