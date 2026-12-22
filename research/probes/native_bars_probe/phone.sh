#!/bin/zsh
# Builds and installs the probe on a physical phone. Results stay on the phone; read them with pull.py.
# usage: PROBE_DEVICE=<udid> PROBE_TEAM=<team id> [PROBE_BUNDLE=<bundle id>] phone.sh [build|install]
set -e
T=${PROBE_TEAM:?set PROBE_TEAM}
export PROBE_BUNDLE=${PROBE_BUNDLE:-dev.rehmatsg.barsProbe}
cd "$(dirname "$0")"
APP=build-device/derived/Build/Products/Debug-iphoneos/BarsProbe.app
if [[ ${1:-build} == build ]]; then
  rm -rf build-device/project; mkdir -p build-device/project
  cp -R Sources project.yml build-device/project/
  (cd build-device/project && xcodegen generate >/dev/null)
  xcodebuild build -project build-device/project/BarsProbe.xcodeproj -scheme BarsProbe \
    -destination "generic/platform=iOS" -derivedDataPath build-device/derived \
    -allowProvisioningUpdates DEVELOPMENT_TEAM=$T CODE_SIGN_STYLE=Automatic -quiet
else
  xcrun devicectl device install app --device ${PROBE_DEVICE:?set PROBE_DEVICE} $APP --quiet
fi
