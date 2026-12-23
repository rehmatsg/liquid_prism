#!/bin/sh
# Generates a probe's Xcode project, builds it for one simulator and installs the app.
# usage: PRISM_SIMULATOR_ID=<udid> build.sh <probe dir>
set -eu
cd "$1"
name=$(sed -n 's/^name: //p' project.yml)
action=build
[ -d Tests ] && action=build-for-testing
xcodegen generate >/dev/null
xcodebuild $action -project "$name.xcodeproj" -scheme "$name" \
  -destination "platform=iOS Simulator,id=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}" \
  -derivedDataPath build CODE_SIGNING_ALLOWED=NO -quiet
xcrun simctl install "$PRISM_SIMULATOR_ID" "build/Build/Products/Debug-iphonesimulator/$name.app"
