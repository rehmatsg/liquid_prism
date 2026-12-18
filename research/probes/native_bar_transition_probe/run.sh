#!/bin/zsh
# Runs UI tests per scene and copies the per-frame samples out of the app container.
# usage: PRISM_SIMULATOR_ID=<udid> run.sh <out dir> "<scenes>" "<tests>"
#   tests: Push Pop SwipeComplete SwipeHalf SwipeCancel Present
# Optional env: APP_ARGS (extra launch arguments, e.g. "--dark"), SUFFIX (file name suffix),
# VIDEO=1 (record the simulator screen for each scene with simctl recordVideo; VIDEO_DISPLAY picks the display),
# CLASS (test class, default BarTransitionTests; TabSectionsTests for Part 2).
set -e
setopt null_glob
U=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}
OUT=$(mkdir -p "${1:?out dir}" && cd "$1" && pwd)
SCENES=${2:?scenes}
TESTS=${3:-"Push Pop SwipeComplete SwipeHalf SwipeCancel"}
BUNDLE=dev.prism.bartransitionprobe
cd "$(dirname "$0")"
git rev-parse HEAD > "$OUT/revision.txt"
for scene in ${=SCENES}; do
  only=()
  for t in ${=TESTS}; do only+=("-only-testing:BarTransitionProbeTests/${CLASS:-BarTransitionTests}/test$t"); done
  if [ -n "$VIDEO" ]; then
    xcrun simctl io $U recordVideo ${VIDEO_DISPLAY:+--display=$VIDEO_DISPLAY} --codec=h264 --force "$OUT/$scene${SUFFIX}.mp4" >/dev/null 2>&1 &
    VPID=$!
    sleep 1
  fi
  TEST_RUNNER_SCENE=$scene TEST_RUNNER_PROBE_OUT="$OUT" TEST_RUNNER_APP_ARGS="$APP_ARGS" TEST_RUNNER_SUFFIX="$SUFFIX" \
    xcodebuild test-without-building -project BarTransitionProbe.xcodeproj -scheme BarTransitionProbe \
    -destination "platform=iOS Simulator,id=$U" -derivedDataPath build CODE_SIGNING_ALLOWED=NO \
    -parallel-testing-enabled NO "${only[@]}" -quiet 2>&1 | grep -E "error|failed|passed" || true
  if [ -n "$VIDEO" ]; then
    kill -INT $VPID; wait $VPID 2>/dev/null || true
  fi
  DATA=$(xcrun simctl get_app_container $U $BUNDLE data)
  mkdir -p "$OUT/samples${SUFFIX}"
  cp "$DATA"/Documents/samples/$scene-*.jsonl "$OUT/samples${SUFFIX}/" 2>/dev/null || true
  cp "$DATA"/Documents/samples/customization-*.json "$DATA"/Documents/samples/snap-*.json "$OUT/samples${SUFFIX}/" 2>/dev/null || true
  rm -f "$DATA"/Documents/samples/*
done
