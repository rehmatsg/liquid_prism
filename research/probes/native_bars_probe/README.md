# Native bars probe (research only)

A SwiftUI app that measures the title bar, toolbars, search and tab bar in
every way the device can be held. Results:
`research/specs/native_bars_layout.md`.

It watches the hinge, orientation and window. Whenever the device holds still
in a position that still misses scenes, it runs them; otherwise it shows the
next position to take, then short jobs only a finger or a fold can do.
Progress is kept across launches, and `See progress` lists what is covered.

Simulators, two at a time, created and deleted by the script:

```sh
cd research/probes/native_bars_probe
PROBE_BUNDLE=dev.prism.barsprobe xcodegen generate
xcodebuild build -project BarsProbe.xcodeproj -scheme BarsProbe \
  -destination "generic/platform=iOS Simulator" -derivedDataPath build CODE_SIGNING_ALLOWED=NO -quiet
./simulators.py ../../../artifacts/native_bars_probe "iPhone 18 Pro"
```

A phone, where `PROBE_BUNDLE` may reuse an installed app's id:

```sh
export PROBE_DEVICE=<udid> PROBE_TEAM=<team id> PROBE_BUNDLE=<bundle id>
./phone.sh build && ./phone.sh install
./pull.py $PROBE_DEVICE $PROBE_BUNDLE ../../../artifacts/native_bars_probe/<name>
```

Each `position-*.jsonl` holds the posture, one `snapshot` per step (elements
with class, frame, opacity, symbol and text, the scroll insets and the
keyboard) and `scene-done` markers; a scene without one was interrupted.
`motion-*.jsonl` and `hand-*.jsonl` hold one record per changed display frame.
`--assume-done <positions and jobs>` and `--progress` open later screens for
checking the guide itself.
