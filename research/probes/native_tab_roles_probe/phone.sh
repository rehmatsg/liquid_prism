#!/bin/zsh
# usage: phone.sh <out dir> [app args...]   Self-driving run on a physical device (no XCUITest).
# PROBE_DEVICE: device udid. PROBE_BUNDLE: installed bundle id. PROBE_SHOTS: seconds after launch to screenshot (default "5").
# PROBE_TOTAL: seconds to wait before copying the samples. Screenshots use the display that devicectl reports active.
D=${PROBE_DEVICE:?set PROBE_DEVICE}
B=${PROBE_BUNDLE:-dev.prism.tabrolesprobe}
out=${1:?out dir}; shift
mkdir -p "$out"; out=$(cd "$out" && pwd)
xcrun devicectl device info displays --device $D --quiet --json-output "$out/displays.json" >/dev/null 2>&1
display=$(python3 -c "
import json,sys
def walk(o):
    if isinstance(o,dict):
        if o.get('active') is True and 'uniqueId' in o: print(o['uniqueId']); sys.exit()
        [walk(v) for v in o.values()]
    elif isinstance(o,list): [walk(v) for v in o]
walk(json.load(open('$out/displays.json')))")
xcrun devicectl device process launch --device $D --terminate-existing -- $B "$@" >/dev/null 2>&1 || { echo "launch failed"; exit 1; }
start=$(date +%s)
for s in ${=PROBE_SHOTS:-5}; do
  now=$(( $(date +%s) - start )); (( s > now )) && sleep $(( s - now ))
  xcrun devicectl device capture screenshot --device $D --display-unique-id "$display" --destination "$out/shot-${s}s.png" >/dev/null 2>&1 || echo "screenshot failed at $s"
done
now=$(( $(date +%s) - start )); total=${PROBE_TOTAL:-0}; (( total > now )) && sleep $(( total - now ))
for f in frames.jsonl $(xcrun devicectl device info files --device $D --domain-type appDataContainer --domain-identifier $B --subdirectory Documents --quiet --json-output /dev/stdout 2>/dev/null | python3 -c "
import json,sys,re
print(' '.join(sorted(set(re.findall(r'dump-[^\"/]*\.json', sys.stdin.read())))))" ); do
  xcrun devicectl device copy from --device $D --domain-type appDataContainer --domain-identifier $B --source "Documents/$f" --destination "$out/$f" >/dev/null 2>&1 || echo "copy failed: $f"
done
echo "$*" > "$out/args.txt"
