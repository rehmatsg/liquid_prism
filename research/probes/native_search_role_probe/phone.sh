#!/bin/zsh
# Builds, installs and launches the probe on a physical phone, then streams its records until it exits.
# usage: PROBE_DEVICE=<udid> PROBE_TEAM=<team id> phone.sh <out.jsonl>
# PROBE_BUNDLE: bundle id to sign (default dev.rehmatsg.searchRoleProbe).
set -e
D=${PROBE_DEVICE:?set PROBE_DEVICE}; T=${PROBE_TEAM:?set PROBE_TEAM}
export PROBE_BUNDLE=${PROBE_BUNDLE:-dev.rehmatsg.searchRoleProbe}
out=${1:?out file}; mkdir -p "${out:h}"; out=${out:A}
cd "$(dirname "$0")"
rm -rf build-device/project; mkdir -p build-device/project
cp -R Sources project.yml build-device/project/
(cd build-device/project && xcodegen generate >/dev/null)
xcodebuild build -project build-device/project/SearchRoleProbe.xcodeproj -scheme SearchRoleProbe \
  -destination "generic/platform=iOS" -derivedDataPath build-device/derived \
  -allowProvisioningUpdates DEVELOPMENT_TEAM=$T CODE_SIGN_STYLE=Automatic -quiet
xcrun devicectl device install app --device $D build-device/derived/Build/Products/Debug-iphoneos/SearchRoleProbe.app --quiet
xcrun devicectl device process launch --console --terminate-existing --device $D $PROBE_BUNDLE 2>&1 \
  | while IFS= read -r line; do
      [[ $line == "PROBE "* ]] && print -r -- "${line#PROBE }" >> "$out" || print -r -- "$line"
    done
