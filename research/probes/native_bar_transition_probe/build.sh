#!/bin/zsh
# Generates the project and builds the app and its UI tests for one simulator.
# usage: PRISM_SIMULATOR_ID=<udid> build.sh
set -e
U=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}
cd "$(dirname "$0")"
xcodegen generate >/dev/null
xcodebuild build-for-testing -project BarTransitionProbe.xcodeproj -scheme BarTransitionProbe \
  -destination "platform=iOS Simulator,id=$U" -derivedDataPath build CODE_SIGNING_ALLOWED=NO -quiet
xcrun simctl install $U build/Build/Products/Debug-iphonesimulator/BarTransitionProbe.app
