#!/usr/bin/env bash
set -euo pipefail
UDID="${SIM_UDID:-5278B874-BD04-4F20-9699-EA8398CF024A}"
export PRISM_SIMULATOR_ID=$UDID
OUT=$(mkdir -p "${1:?Provide output directory}" && cd "$1" && pwd)
cd "$(dirname "$0")"
../build.sh .

CASES=${PROBE_CASES:-StretchDrags StretchSweep SheetRubberBand MergeSweep MergeTintAndShapes}
for testCase in $CASES; do
  DATA=$(xcrun simctl get_app_container "$UDID" dev.prism.stretchmerge data 2>/dev/null || true)
  [ -n "$DATA" ] && rm -rf "$DATA/Documents/measurements"
  TEST_RUNNER_PROBE_OUT="$OUT" ../ui_test.sh . "StretchMergeSpecsTests/StretchMergeTests/test$testCase"
  DATA=$(xcrun simctl get_app_container "$UDID" dev.prism.stretchmerge data)
  mkdir -p "$OUT/$testCase"
  rm -rf "$OUT/$testCase/measurements"
  cp -R "$DATA/Documents/measurements" "$OUT/$testCase/"
done
