#!/bin/zsh
# usage: run.sh <name> <seconds> <app args...>
U=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}
name=$1; secs=$2; shift 2
cd "$(dirname "$0")"
mkdir -p vid
xcrun simctl terminate $U dev.prism.adaptprobe >/dev/null 2>&1
rm -f vid/$name.mp4
xcrun simctl io $U recordVideo --display=1 --codec=h264 --force vid/$name.mp4 >/dev/null 2>&1 &
rec=$!
sleep 1.5
xcrun simctl launch $U dev.prism.adaptprobe "$@" >/dev/null
sleep $secs
kill -INT $rec; wait $rec 2>/dev/null
xcrun simctl terminate $U dev.prism.adaptprobe >/dev/null 2>&1
ls -la vid/$name.mp4 | awk '{print $5}'
