# Liquid Prism research app

Benchmarks, native parity fixtures, simulator drivers and measurement probes
for maintaining Liquid Prism. Nothing here ships: `.pubignore` excludes
`research/` from the package archive, the root analysis excludes it, and the
example app carries none of its channels or dependencies.

`research/` is a Flutter app package, `liquid_prism_research`
(`publish_to: none`). It depends on:

- `liquid_prism` (path `..`), the package under test;
- `liquid_prism_example` (path `../example`), so the showcase drivers can run
  the shipped showcase with a driver extension;
- `liquid_glass_easy: 4.3.0`, for `bench_main.dart`'s `lge` and `lgeblur` modes;
- `flutter_driver` and `flutter_test` (dev).

Its iOS runner (`ios/Runner/AppDelegate.swift`) registers the research-only
method channels: `liquid_prism/bench` (device telemetry), `liquid_prism/parity`
(SwiftUI glass overlay, tint amount, filter dumps) and
`liquid_prism/hdr_probe` (Metal layer EDR state). Its macOS runner (Impeller
enabled) hosts the GPU benchmark. The iOS app keeps the example's bundle id,
`dev.rehmatsg.liquidPrismExample`, and team, so the existing provisioning
profiles and every script that launches that id keep working without an Xcode
account. Installing it replaces the showcase app on that simulator or phone;
reinstall the example afterwards when you need it.

| Path | Contents |
| --- | --- |
| `benchmarks/` | Entry points: benchmarks, parity and probe fixtures, focused demos |
| `test_driver/` | Driver-extension fixtures and the host scripts that drive them |
| `test/` | Widget tests of the demos (`flutter test`) |
| `probes/` | Native SwiftUI/UIKit probes and capture/analysis scripts |
| `specs/` | Measured native values and the notes that record them |
| `ios/`, `macos/` | Runners for the research app |

## Setup and checks

```sh
cd research
flutter pub get
flutter analyze
flutter test
```

Run Flutter commands below from `research/` and Python or shell scripts from
the repository root, unless a section says otherwise. After included GLSL
changes, `rm -rf research/.dart_tool/flutter_build` before building; a hot
restart cannot replace a cached shader program.

## Benchmarks and fixtures

| Entry point | Run | Native side |
| --- | --- | --- |
| `benchmarks/bench_main.dart` | `flutter run --profile -d <iphone> -t benchmarks/bench_main.dart --dart-define=MODE=prism` | `liquid_prism/bench` |
| `benchmarks/gpu_bench_main.dart` | `research/probes/gpu_bench/run.py` ([README](probes/gpu_bench/README.md)) | macOS runner |
| `benchmarks/stress_main.dart` | `research/probes/stress/run.py --device <iphone>` or `--macos` ([README](probes/stress/README.md)) | `liquid_prism/bench`, `liquid_prism/stress_web` view |
| `benchmarks/parity_main.dart` | `python3 research/probes/glass_parity/capture.py sim --udid <sim> --build` ([README](probes/glass_parity/README.md)) | `liquid_prism/parity` |
| `probes/hdr_probe/main.dart` | `python3 research/probes/hdr_probe/run.py --device <id>` ([README](probes/hdr_probe/README.md)) | `liquid_prism/hdr_probe`, `liquid_prism/parity` |
| `benchmarks/edge_probe_main.dart` | `SIM=<udid> research/probes/native_edge_sampling_probe/run_flutter_ios.sh` ([README](probes/native_edge_sampling_probe/README.md)) | none |
| `benchmarks/glass_transition_main.dart` | `flutter run -t benchmarks/glass_transition_main.dart --dart-define=DILATION=6`; toggles a matched and a materializing button beside a neighbour | none |
| `benchmarks/transform_main.dart` | `flutter run -t benchmarks/transform_main.dart --dart-define=PRISM_TRANSFORM_MODE=filter` | none |
| `benchmarks/scroll_edge_main.dart` | `flutter run -t benchmarks/scroll_edge_main.dart` | none |
| `benchmarks/chrome_main.dart` | `flutter run -t benchmarks/chrome_main.dart` | none |
| `benchmarks/controls_main.dart` | `flutter run -t benchmarks/controls_main.dart` | none |
| `benchmarks/composition_main.dart` | `flutter run -t benchmarks/composition_main.dart` | none |
| `benchmarks/tab_pull_main.dart` | `flutter run -t benchmarks/tab_pull_main.dart`; holds the first tab and pulls it to five poses, four seconds apart | none; compare with `testTabPullSweep` in `probes/native_stretch_merge_probe` |
| `benchmarks/sheet_title_main.dart` | `flutter run -t benchmarks/sheet_title_main.dart`; opens the scaffold lab page in a sheet for [the sheet spec](specs/native_sheet_spec.md) | none |
| `benchmarks/device_checks_main.dart` | `research/probes/device_checks/run.py --device <iphone>` ([README](probes/device_checks/README.md)) | `liquid_prism/parity`, `liquid_prism/bench` |
| `benchmarks/readme_shots_main.dart`, `readme_duo_main.dart`, `readme_demos_main.dart` | README images and clips ([README](probes/readme_shots/README.md)) | none |

Fixtures that show one page start through `runFixture` in
`benchmarks/fixture_app.dart`. Harnesses that drive the example's showcase find
its state, tabs and assets through `benchmarks/showcase_handle.dart`.

`bench_main.dart` modes: `none`, `prism`, `prismnoscale`, `prismnoblur`,
`chrome`, `lge`, `lgeblur`. `DURATION` sets the scripted seconds (default 600)
and `IDLE=true` holds a static frame for cooldown. It prints `BENCH {json}`
every 10 s and mirrors the lines to the app's `tmp/bench.log`, readable with
`devicectl device copy from --domain-type appDataContainer`. It needs the iOS
runner's channel, so it does not run on macOS.

`stress_main.dart` is the repeatable glass stress scenario: eight fixed phases
(fast flings under the chrome, nested groups merging, push, pop and back
swipes, glass under filtered and translucent ancestors, `showCupertinoSheet`,
tab bar and slider drags, a growing composer, chrome over a native web view)
driven by synthetic pointer events. It writes `prism_stress_report.json`
(per-phase build and raster p50/p90/p99/max, missed 60 and 120 Hz frames, peak
memory, thermal state) and `prism_stress_summary.md` to the app's temporary
directory and exits. `probes/stress/compare.py` diffs two reports and flags
regressions.

`transform_main.dart` also reads `PRISM_TRANSFORM_T` (0 to 1, or -1 to animate)
and `PRISM_TRANSFORM_HOLD=true`.

## Simulator drivers

Launch a fixture with `flutter run -d <simulator> -t <fixture>`, then run the
host script from `research/` in another terminal with the printed VM service
URL in `DART_VM_SERVICE_URL`, the simulator in `PRISM_SIMULATOR_ID`, and the
output directory variable the script names. Use a fresh output directory.

| Fixture | Host scripts |
| --- | --- |
| `test_driver/showcase.dart` (the example's showcase) | `showcase_screenshots.dart`, `unified_lens_video.dart`, `switch_tap_video.dart`, `capture_refresh.dart`, `native_showcase_compare.dart` |
| `test_driver/controls.dart` | `controls_video.dart`, `gesture_ownership.dart` |
| `test_driver/chrome.dart` | `chrome_video.dart` |
| `test_driver/composition.dart` | `composition_check.dart` |
| `test_driver/navigation.dart` | `navigation_check.dart` |
| `test_driver/native_defaults.dart` | `capture_native_defaults.dart` ([README](probes/native_defaults/README.md)) |
| `benchmarks/readme_demos_main.dart` | `record_readme_demos.dart` |

For example:

```sh
flutter run -d <simulator> -t test_driver/showcase.dart
DART_VM_SERVICE_URL=<printed-vm-uri> PRISM_SIMULATOR_ID=<simulator> \
PRISM_SCREENSHOT_OUT=<absolute-output-directory> dart test_driver/showcase_screenshots.dart
```

A new host script connects, records and takes screenshots through
`test_driver/support/host.dart`; a new fixture answers its requests with the
helpers in `test_driver/support/fixture.dart`. The scripts use the `simctl` of
the Xcode that `xcode-select` or `DEVELOPER_DIR` selects.

`unified_lens_video.dart` (except its `tabs` case), `switch_tap_video.dart` and
several `native_showcase_compare.dart` cases look for pages and labels that the
example's showcase does not have: they stop with an error or capture the wrong
page.

`gesture_ownership.dart` prints PASS/FAIL per case and exits non-zero on a
failure; its native counterpart is `ControlGestureTests` in
`probes/native_control_probe`. `native_showcase_compare.dart` also needs the
SwiftUI reference from `probes/native_showcase` installed and launched with
`--inspect`.

## Native probes

Each directory under `probes/` documents its own build and capture steps:
[bar transitions](probes/native_bar_transition_probe/README.md),
[bars by posture](probes/native_bars_probe/README.md),
[device checks](probes/device_checks/README.md),
[glass parity](probes/glass_parity/README.md),
[GPU benchmark](probes/gpu_bench/README.md),
[glass stress](probes/stress/README.md),
[HDR rim](probes/hdr_probe/README.md),
[native defaults](probes/native_defaults/README.md),
[dispersion and navigation](probes/native_dispersion_probe/README.md),
[edge sampling](probes/native_edge_sampling_probe/README.md),
[package features](probes/native_package_features_probe/README.md),
[scroll edge](probes/native_scroll_edge_probe/README.md),
[music search](probes/native_music_search_probe/README.md),
[native showcase](probes/native_showcase/README.md),
[README images](probes/readme_shots/README.md),
[rim contrast](probes/rim_contrast/README.md),
[search role](probes/native_search_role_probe/README.md),
[tab roles](probes/native_tab_roles_probe/README.md) and
[title motion](probes/title_motion_probe/README.md). `native_adaptive_glass_probe`,
`native_chrome_probe`, `native_control_probe`, `native_state_probe` and
`native_stretch_merge_probe` are described in their specs under `specs/`.
`native_menu_ui_probe` drives the shipped example app, not this one; its tests
look for pages of an earlier showcase and fail at the first step.

The probes share these files in `probes/`:

| File | Use |
| --- | --- |
| `build.sh <probe>` | Generates, builds and installs an XcodeGen probe on the simulator in `PRISM_SIMULATOR_ID` |
| `ui_test.sh <probe> <test>...` | Runs UI tests of a probe that `build.sh` built |
| `build_phone.sh <probe>` | Builds a probe for a phone with `PROBE_TEAM` and `PROBE_BUNDLE`; only for probes whose `project.yml` lists nothing outside `Sources` |
| `harness.py` | Paths, profile builds, and `simctl` and `devicectl` calls for the Python scripts |
| `shared/` | Swift and Objective-C sources that a probe lists in its `project.yml`: launch arguments, private filter inputs, and the chrome and control probes' extractor |

Captures, recordings and generated reports stay in the ignored `artifacts/`
and `_research/` folders at the repository root.
