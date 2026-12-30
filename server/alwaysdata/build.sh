#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
docker build --platform linux/amd64 --file server/Dockerfile --target alwaysdata \
    --build-arg SLOWKA_VERSION --output type=tar,dest=server/alwaysdata/program.tar .
