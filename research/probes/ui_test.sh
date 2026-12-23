#!/bin/sh
# Runs UI tests of a probe that build.sh built.
# usage: PRISM_SIMULATOR_ID=<udid> ui_test.sh <probe dir> <target/class/test>...
set -eu
cd "$1"
shift
name=$(sed -n 's/^name: //p' project.yml)
for test; do
  shift
  set -- "$@" "-only-testing:$test"
done
xcodebuild test-without-building -project "$name.xcodeproj" -scheme "$name" \
  -destination "platform=iOS Simulator,id=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}" \
  -derivedDataPath build CODE_SIGNING_ALLOWED=NO -parallel-testing-enabled NO "$@" -quiet
