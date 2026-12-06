# Glass stress scenario

`run.py` runs one scripted pass of `research/benchmarks/stress_main.dart` in
profile mode and pulls a JSON report and a markdown summary; `compare.py`
diffs two reports and flags regressions. Use it to compare commits on the same
device, and as the frame-metric harness for the device checks of #92 (#124,
#125, #127).

```sh
research/probes/stress/run.py --device <iphone-udid>        # build, install, run, pull
research/probes/stress/run.py --macos                       # the same pass on this Mac
research/probes/stress/compare.py <base>/prism_stress_report.json <head>/prism_stress_report.json
```

## The scenario

The script is fixed: every run sends the same synthetic pointer events
through Flutter's gesture arena, sampled once per frame and timed by frame
timestamps, so flings, swipes and drags have real velocities. Before each
phase the app pops to its first route, shows the phase's page and waits
800 ms; only the script itself is measured.

| Phase | What it does | Serves |
| --- | --- | --- |
| `scroll-fling` | Six fast flings of 400 rows, each with a glass label and a glass button, under the scroll edge, toolbar and tab bar | |
| `group-merge` | Three nested `PrismGroup`s whose members slide together until they merge and apart, over moving content, three times | |
| `route-swipe` | Push a page with the same toolbar and tab bar, fling it, cancel a back swipe halfway, complete one, push again and tap back | #127 |
| `filtered-ancestors` | Glass moving inside `Opacity`, `FadeTransition`, `ImageFiltered`, `ColorFiltered`, `ShaderMask` and an offset `BackdropFilter` | #124 |
| `cupertino-sheet` | `showCupertinoSheet` over the feed (its filtered, scaled transform) with a toolbar page; drag the sheet and let it settle, fling inside it, close it | #125 |
| `controls` | Tab bar pull and drags across tabs, slider drags end to end, four switch taps | |
| `composer` | Focus a multi-line `PrismTextField` composer (the keyboard opens on a phone), type until it grows to six lines, dismiss | |
| `platform-view` | Toolbar and tab bar over the iOS runner's animating `WKWebView`, with tab switches, a held toolbar item and a tab bar pull; skipped elsewhere | |

## The report

`prism_stress_report.json` (schema `liquid_prism.stress/1`) has `label`
(`--label`, or the commit; baked in at build time), `startedAt`, `device`
(platform, OS, build mode, logical size, pixel ratio, display refresh rate),
`budgetsMs`, one entry per phase in the order above, and `total` over every
measured frame. Each phase has `status` (`ran` or `skipped` with
`skipReason`), `durationMs`, `frames`, `buildMs` and `rasterMs` as
`p50`/`p90`/`p99`/`max`, `missed60` and `missed120`, `peakRssMb` and
`endRssMb`, and `thermalState`. Every key is always present; a skipped phase
has nulls. Bump the schema version when a key changes.

- Frames come from `FrameTiming` and belong to the phase during which the
  engine began them (frame numbers from `PlatformDispatcher.frameData`), so a
  batch reported late still lands in the right phase.
- Percentiles are nearest-rank over the phase's frames.
- A frame misses a budget when its build or raster time exceeds it:
  16.7 ms for `missed60`, 8.3 ms for `missed120`. The UI and raster threads
  pipeline, so this counts dropped frames, not latency.
- `peakRssMb` is the highest resident memory sampled every 100 ms during the
  phase; `endRssMb` is the value when it ends.
- `thermalState` is `ProcessInfo.thermalState` at the end of the phase from the
  iOS runner's `liquid_prism/bench` channel (`nominal`, `fair`, `serious`,
  `critical`); null on macOS.

## Comparing runs

`compare.py base.json head.json` prints a table per phase and exits 1 when
something regressed (2 when the reports cannot be compared):

- a build or raster p50, p90 or p99 grew by more than `--threshold` percent
  (default 10) and by more than `--min-ms` (default 0.5); `max` is shown but
  never flagged;
- `missed60` or `missed120`, as a share of the phase's frames, grew by more
  than `--missed-points` percentage points (default 2);
- `peakRssMb` grew by more than `--memory-threshold` percent (default 10).

It notes device differences (OS, size, refresh rate, build mode) and phases
that one report skipped. Compare runs from the same device, in the same
thermal state, with the same brightness and power source.

## On a phone

`run.py --device <udid>` builds `flutter build ios --profile` from
`research/`, installs `build/ios/iphoneos/Runner.app` with
`xcrun devicectl device install app`, overwrites any old report in the app's
`tmp/`, launches the app with `devicectl device process launch
--terminate-existing`, and polls `devicectl device copy from --domain-type
appDataContainer` every 10 s until a report started after the launch appears
(default timeout 300 s). The app has the example's bundle id
(`dev.rehmatsg.liquidPrismExample`), so it replaces the showcase; reinstall
the example afterwards. Find the udid with `xcrun devicectl list devices`.

Before a run: unlock the phone and turn off Auto-Lock, unplug it (charging
heats it), let it cool to `nominal`, close other apps, and keep it on the same
Wi-Fi as the Mac for wireless runs. The bench channel pins brightness to 50%
and keeps the screen awake. For a baseline, run each commit two or three times
and keep the median report; the first run after an install also compiles
shaders.

## On this Mac

`run.py --macos` builds `flutter build macos --profile` and runs the app
binary directly, reading the report paths it prints. The Mac renders at 2x in
8-bit colour in an 800x600 window, with no thermal state and no
`platform-view` phase, so its numbers are only comparable with other Mac runs.
Use it to check the scenario itself, or for a quick A/B before a phone run.

## Not verified yet

The scenario, the report and the comparison were verified on macOS (a full
`run.py --macos` pass: about 5,000 frames, all assigned to their phases) and
in widget tests (`research/test/stress_scenario_test.dart`,
`research/test/stress_report_test.dart`, and
`python3 -m unittest discover -s research/probes/stress`). Nothing has run on a
phone yet, so these remain to be checked on the first device run, together
with recording the baseline numbers for the current release:

- the `devicectl` install, launch, `copy to` and `copy from` steps of `run.py`;
- the `platform-view` phase and the runner's `liquid_prism/stress_web` view
  (it compiles: `flutter build ios --profile --no-codesign` succeeds);
- the composer phase with a real keyboard;
- thermal state from the bench channel during the run.

The research app has no Android runner, so Android is not covered.
