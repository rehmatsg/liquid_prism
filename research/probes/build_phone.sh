#!/bin/sh
# Builds a probe for a physical phone, in <probe dir>/build-device/derived.
# usage: PROBE_TEAM=<team id> PROBE_BUNDLE=<bundle id> build_phone.sh <probe dir>
set -eu
: "${PROBE_TEAM:?set PROBE_TEAM}" "${PROBE_BUNDLE:?set PROBE_BUNDLE}"
cd "$1"
name=$(sed -n 's/^name: //p' project.yml)
rm -rf build-device/project
mkdir -p build-device/project
cp -R Sources project.yml build-device/project/
(cd build-device/project && xcodegen generate >/dev/null)
xcodebuild build -project "build-device/project/$name.xcodeproj" -scheme "$name" \
  -destination "generic/platform=iOS" -derivedDataPath build-device/derived \
  -allowProvisioningUpdates "DEVELOPMENT_TEAM=$PROBE_TEAM" CODE_SIGN_STYLE=Automatic -quiet
