#!/bin/zsh
# usage: run.sh [--build] <scene,scene,...> [raw output folder]
# Renders README scenes offscreen on this Mac. Set README_SHOTS_HDR=1 to also
# write extended-range float captures (.f32) for hdr.py.
set -e
cd "$(dirname "$0")/../.."
data="$HOME/Library/Containers/dev.rehmatsg.liquidPrismResearch/Data/Documents"
app=build/macos/Build/Products/Debug/liquid_prism_research.app/Contents/MacOS/liquid_prism_research
if [[ $1 == --build ]]; then
  shift
  flutter build macos --debug -t benchmarks/readme_shots_main.dart
fi
mkdir -p "$data/readme_shots"
if [[ -n $README_SHOTS_WALLPAPER ]]; then cp "$README_SHOTS_WALLPAPER" "$data/golden-gate.png"; fi
README_SHOTS_ONLY=$1 README_SHOTS_GOLDEN_GATE="$data/golden-gate.png" "$app" 2>&1 | grep -E "^SHOTS_"
if [[ -n $2 ]]; then mkdir -p "$2" && cp "$data"/readme_shots/*.png "$2"/; fi
echo "raw output: $data/readme_shots"
