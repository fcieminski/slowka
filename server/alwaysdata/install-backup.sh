#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
exec ../backup/schedule.sh "$PWD/download-backup.sh"
