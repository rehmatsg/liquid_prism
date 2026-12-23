#!/bin/zsh
# Captures the bottom scroll edge of SwiftUI and of Prism in the same scenes.
# usage: PRISM_SIMULATOR_ID=<udid> bottom.sh <out dir>
# Writes native/ and prism/ screenshots and the native layer dumps in extracted/.
set -e
U=${PRISM_SIMULATOR_ID:?set PRISM_SIMULATOR_ID}
mkdir -p "${1:?out dir}"/{native,prism,extracted}; OUT=$(cd "$1" && pwd)
cd "$(dirname "$0")"
../build.sh .
(cd ../.. && flutter build ios --simulator --debug -t benchmarks/bottom_edge_main.dart)
xcrun simctl install $U ../../build/ios/iphonesimulator/Runner.app
NATIVE=dev.prism.scrolledgespec
PRISM=dev.rehmatsg.liquidPrismExample
shoot() { xcrun simctl io $U screenshot "$OUT/$1.png" >/dev/null 2>&1; }
for scene in {two,tabs,safeAreaBar}-rows-mid-light-{unset,automatic,soft,hard} two-rows-mid-light-{unset,soft}-list one-rows-mid-light-{unset,soft} two-{black,stripes}-mid-light-{soft,hard} two-rows-{top,end}-light-soft {two,tabs}-rows-mid-dark-{unset,soft} two-black-mid-dark-soft; do
  IFS=- read bar content at mode style list <<< $scene
  a=(--bottomEdge $bar --content $content --at $at)
  [ $mode = dark ] && a+=(--dark)
  [ $style = unset ] || a+=(--style $style)
  [ -z "$list" ] || a+=(--list)
  xcrun simctl launch --terminate-running-process $U $NATIVE $a >/dev/null
  sleep 2.4
  shoot native/$scene
  xcrun simctl terminate $U $NATIVE
done
cp "$(xcrun simctl get_app_container $U $NATIVE data)"/Documents/extracted/bottom-*.json "$OUT/extracted/"
TMP="$(xcrun simctl get_app_container $U $PRISM data)/tmp"; mkdir -p "$TMP"
for scene in {none,two,one,tabs}-rows-mid-light two-{black,stripes}-mid-light two-rows-{top,end}-light {two,tabs}-rows-mid-dark; do
  echo $scene > "$TMP/bottom_edge"
  xcrun simctl launch --terminate-running-process $U $PRISM >/dev/null
  sleep 4
  shoot prism/$scene
done
