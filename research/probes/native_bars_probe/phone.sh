#!/bin/zsh
# Builds and installs the probe on a physical phone. Results stay on the phone; read them with pull.py.
# usage: PROBE_DEVICE=<udid> PROBE_TEAM=<team id> [PROBE_BUNDLE=<bundle id>] phone.sh [build|install]
set -e
export PROBE_BUNDLE=${PROBE_BUNDLE:-dev.rehmatsg.barsProbe}
cd "$(dirname "$0")"
APP=build-device/derived/Build/Products/Debug-iphoneos/BarsProbe.app
if [[ ${1:-build} == build ]]; then
  ../build_phone.sh .
else
  xcrun devicectl device install app --device ${PROBE_DEVICE:?set PROBE_DEVICE} $APP --quiet
fi
