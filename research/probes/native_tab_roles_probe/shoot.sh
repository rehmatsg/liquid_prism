#!/bin/zsh
# usage: shoot.sh <out dir> [app args...]   Launches the app without XCUITest, waits, screenshots and copies the samples.
U=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}
out=${1:?out dir}; shift
mkdir -p "$out"
xcrun simctl terminate $U dev.prism.tabrolesprobe >/dev/null 2>&1
xcrun simctl launch $U dev.prism.tabrolesprobe "$@" >/dev/null
sleep ${PROBE_SETTLE:-4}
xcrun simctl io $U screenshot ${PROBE_DISPLAY:+--display=$PROBE_DISPLAY} --type=png "$out/shot.png" >/dev/null 2>&1
sleep ${PROBE_TAIL:-0}
xcrun simctl terminate $U dev.prism.tabrolesprobe >/dev/null 2>&1
data=$(xcrun simctl get_app_container $U dev.prism.tabrolesprobe data)
cp "$data"/Documents/frames.jsonl "$data"/Documents/dump-*.json "$out"/ 2>/dev/null || true
echo "$*" > "$out/args.txt"
