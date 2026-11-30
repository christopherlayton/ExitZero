#!/bin/zsh
# Build, then launch the app. Extra arguments go to the app, e.g.
#   scripts/run.sh -ProgressFile /tmp/try.json -UnlockAll YES
set -euo pipefail
cd "$(dirname "$0")/.."
./scripts/build.sh
open build/DerivedData/Build/Products/Debug/ExitZero.app --args "$@"
