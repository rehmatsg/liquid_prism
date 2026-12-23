#!/bin/zsh
# usage: run.sh <out.png> <app args...>   (build first with ../build.sh .)
U=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}
out=$1; shift
xcrun simctl terminate $U dev.prism.stateprobe >/dev/null 2>&1
xcrun simctl launch $U dev.prism.stateprobe "$@" >/dev/null
sleep ${PROBE_SETTLE:-2.5}
mkdir -p "$(dirname "$out")"
xcrun simctl io $U screenshot --display=${PROBE_DISPLAY:-1} --type=png "$out" >/dev/null 2>&1
xcrun simctl terminate $U dev.prism.stateprobe >/dev/null 2>&1
