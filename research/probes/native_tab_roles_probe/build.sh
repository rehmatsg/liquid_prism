#!/bin/zsh
set -e
U=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}
cd "$(dirname "$0")"
xcodegen generate >/dev/null
xcodebuild build-for-testing -project TabRolesProbe.xcodeproj -scheme TabRolesProbe -destination "platform=iOS Simulator,id=$U" -derivedDataPath build CODE_SIGNING_ALLOWED=NO -quiet
xcrun simctl install $U build/Build/Products/Debug-iphonesimulator/TabRolesProbe.app
