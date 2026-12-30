#!/bin/bash
set -euo pipefail
folder="$(dirname "$0")"
website="$(cat "$folder/website")"
question="$1"
shift

exec curl --silent --show-error --fail-with-body --proto "=https" --connect-timeout 30 --speed-limit 1 --speed-time 300 \
    --header "@$folder/management-key" --header "Origin: $website" "$@" "$website/api/management/$question"
