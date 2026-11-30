#!/bin/zsh
# Regenerate the Xcode project and run the unit tests. Extra arguments go to xcodebuild,
# e.g. scripts/test.sh -only-testing:ExitZeroTests/ProgressTests
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer
xcodegen generate --quiet
xcodebuild -project ExitZero.xcodeproj -scheme ExitZero -configuration Debug \
  -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData test -quiet "$@"
echo "Tests passed."
