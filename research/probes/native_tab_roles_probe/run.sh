#!/bin/zsh
# usage: run.sh <out dir> <test name> [app args...]   (build first with build.sh)
# Runs one XCUITest case with the app args, then copies frames.jsonl and the hierarchy dumps beside its screenshots.
set -e
U=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}
out=${1:?out dir}; test=${2:?test name}; shift 2
mkdir -p "$out"; out=$(cd "$out" && pwd)
cd "$(dirname "$0")"
TEST_RUNNER_PROBE_OUT="$out" TEST_RUNNER_PROBE_ARGS="$*" TEST_RUNNER_PROBE_SELECTED="${PROBE_SELECTED:-Home}" TEST_RUNNER_PROBE_ROUNDS="${PROBE_ROUNDS:-2}" xcodebuild test-without-building -project TabRolesProbe.xcodeproj -scheme TabRolesProbe -destination "platform=iOS Simulator,id=$U" -derivedDataPath build CODE_SIGNING_ALLOWED=NO -parallel-testing-enabled NO "-only-testing:TabRolesProbeTests/TabRolesProbeTests/$test" -quiet || echo "xcodebuild test failed: $test"
data=$(xcrun simctl get_app_container $U dev.prism.tabrolesprobe data)
cp "$data"/Documents/frames.jsonl "$data"/Documents/motion.jsonl "$data"/Documents/dump-*.json "$out"/ 2>/dev/null || true
echo "$*" > "$out/args.txt"
