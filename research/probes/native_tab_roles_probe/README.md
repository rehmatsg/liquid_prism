# Native tab roles probe (research only)

SwiftUI `TabView` fixture for `Tab(role: .prominent)`, `Tab(role: .search)`,
`.tabBarMinimizeBehavior(_:)` and `.tabViewBottomAccessory`. Results:
`research/specs/native_tab_roles_spec.md`.

Use a throwaway simulator (iOS 27.0 iPhone 17 Pro, or iOS 27.1 iPhone Duo).
From the repository root:

```sh
export PRISM_SIMULATOR_ID=<throwaway simulator udid>
research/probes/build.sh research/probes/native_tab_roles_probe
# Resting scene, no XCUITest (PROBE_DISPLAY=1 on the Duo):
research/probes/native_tab_roles_probe/shoot.sh artifacts/native_tab_roles_probe/iphone/rest-prominent-light --prominent --duration 6
# Gesture scene through XCUITest:
research/probes/native_tab_roles_probe/run.sh artifacts/native_tab_roles_probe/iphone/minimize-down-light testMinimizeCycle --min onScrollDown
```

App arguments are listed in the spec's Method table. Tests: `testRest`,
`testProminentTap`, `testSearchTap`, `testMinimizeSteps`,
`testMinimizeSlowLong`, `testMinimizeCycle`, `testMinimizeUp`,
`testMinimizedTrailingTap`, `testAccessoryMinimize`, and the motion tests
`testMotionMinimizeTap`, `testMotionMinimizeSlow`, `testMotionMinimizeTop`,
`testMotionSearch` (`PROBE_ROUNDS` sets the open and close rounds) and
`testMotionProminent`. Test coordinates assume
the 402 × 874 iPhone; tab taps use labels and work on the Duo.

Each run leaves `frames.jsonl` (one JSON line per display frame),
`dump-*.json` (full hierarchy 1.5 s after each state change), screenshots,
`*-markers.txt` (test uptime markers, same clock as `frames.jsonl`) and
`*-ax.txt` (`app.debugDescription`). Read them with:

```sh
python3 research/probes/native_tab_roles_probe/summarize.py <dump.json>
python3 research/probes/native_tab_roles_probe/track.py <frames.jsonl> c=_UILiquidLensView img=plus +offset --from <t> --to <t>
python3 research/probes/native_tab_roles_probe/pixels.py <shot.png> <x> <y> <w> <h>
```

`--motion` replaces the view sampler with `Sources/MotionExtractor.m`, which
intercepts Core Animation animations and UIKit spring constructors and samples
every bottom-chrome layer each frame into `motion.jsonl`
(`research/specs/native_tab_roles_motion_spec.md`, Method). Read and fit it
with:

```sh
research/probes/native_tab_roles_probe/run.sh artifacts/native_tab_roles_probe/motion/iphone/min-tap-4tabs testMotionMinimizeTap --motion --min onScrollDown --duration 30
python3 research/probes/native_tab_roles_probe/motion.py events <motion.jsonl> --from 7 --to 9
python3 research/probes/native_tab_roles_probe/motion.py track <motion.jsonl> cls=CASDFElementLayer#2 --from 7 --to 9
uv run research/probes/native_tab_roles_probe/fit.py <motion.jsonl> <layer id> bw --from 7.5 --to 8.4 --start 360 --end 48 --velocity
```

`--auto "select:10@4;search:on@6;dump:label@8"` drives selection and search
from timers for devices where XCUITest cannot run. `phone.sh` runs such a scene
on a physical device: build with `build-device` signing settings, install with
`devicectl`, then
`PROBE_DEVICE=<udid> PROBE_BUNDLE=<bundle id> PROBE_SHOTS="3 6" PROBE_TOTAL=8 phone.sh <out> --prominent --auto "select:10@4" --duration 7`.
It screenshots the display `devicectl` reports active and copies the samples
from the app container.
