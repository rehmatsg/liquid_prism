# Testing and verification

## Local checks

```sh
./tool/check.sh
flutter pub publish --dry-run
```

`tool/check.sh` runs:
1. `flutter pub get` (root and `example/`)
2. `dart format --output=none --set-exit-if-changed lib test example/lib example/test example/integration_test`
3. `flutter analyze --fatal-infos` (root and `example/`), then
   `dart fix --compare-to-golden` in `test_fixes/`, which checks that
   `lib/fix_data.yaml` migrates the 1.x call sites there to their `.expect`
   files
4. `flutter test --timeout=30s` (root and `example/`)
5. `python3 -m unittest discover -s test/tooling -p 'test_*.py'`
6. `python3 tool/release.py check`
7. `python3 tool/check_doc_links.py`, which fails on a relative link in
   published Markdown that leaves the package archive

## Native iOS checks

```sh
xcodebuild test -scheme liquid_prism-Package -destination 'platform=iOS Simulator,id=<simulator-id>'
pod ipc spec ios/liquid_prism.podspec > /dev/null
cd example && flutter build ios --simulator --debug
```

When you touch `DeviceGlass.swift`, `SensorHousing.swift` or the manifests,
also run the Swift tests with `LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS=1` and a
fresh `-derivedDataPath`, as CI does. Xcode reuses a package manifest it has
already evaluated, so the variable has no effect on an existing build folder.

## Test structure

Tests mirror `lib/src/`:
- `test/core/` — materials, shapes, palette, theme, value equality & non-rebuild guarantees, API surface contract, badges, haptics
- `test/rendering/` — surface fallback, grouping, fill sharing, shadows, transitions, edge blur, spectral dispersion, HDR display, frame budget
- `test/controls/` — buttons, switches, sliders, segmented controls, search fields, gesture ownership, pressable, selection
- `test/navigation/` — scaffold, sliver app bar, navigation title motion/minimization, tab bars, toolbars, scroll edges, refresh, system chrome
- `test/menu/` — native platform interface, wire serialization, fallback menu, menu regions
- `test/tooling/` — developer script and version check tests
- `test/testing/` — the public `package:liquid_prism/testing.dart` hooks
- `test/fixtures/` — captured native values the parity tests compare against

Shared helpers live in `test/support/`: `view.dart` sizes the test window as
a device (`phone`, `window` with `iPhone`, `duo`, `iPad` and friends) and holds
the `iOS` platform variant; `navigation.dart` holds sliver rows, sized tabs,
tab bar finders and the navigation bar page; `rendering.dart` holds the glass
harness, pixel reads and the uniform digest. Reach for them before writing a
local copy, and import them, never another `_test.dart` file.

## Leak tracking

`test/flutter_test_config.dart` enables `LeakTesting` for every `testWidgets` in the package tests, so a test fails when a notifier, animation, controller or focus node it created is never disposed. Dispose what you create, in `lib/` and in tests, rather than ignoring the leak. The config calls `PrismTesting.ensureInitialized()` from `package:liquid_prism/testing.dart`, which creates the app-lifetime singletons (`SystemChromeListener.instance`, `PrismDisplay.headroom`, `PrismPlatform.iosVersion`) before tracking starts, because they are never disposed by design. Tests reset Prism's global state with `PrismTesting.reset()` and fake menus, the color picker and system chrome through the same library, as an app's tests would; tests of the bridges themselves keep the internal fakes under `test/menu/`. Pass `experimentalLeakTesting: LeakTesting.settings.withCreationStackTrace()` to a failing `testWidgets` to see where a leaked object was created.

## Real renderer verification

Headless widget tests exercise the frosted fallback and do not prove GPU shader output. `flutter test --enable-impeller` runs shader filters on the host: `(cd example && flutter test --enable-impeller test/content_lens_test.dart)` checks the tab foreground lens's pixels, and is skipped without the flag. After renderer or shader changes, run the showcase on a real Impeller simulator or device:

```sh
./tool/run_example.sh <device-id>
```

Hot reload/restart works for Dart changes; stop and rebuild the app after GLSL changes.

For toasts, open **Components → Toasts**, select Stack, set Duration to Stay and
tap the photo icon. Show three messages, expand them and show
another message. Tap Undo on the older archive toast. The confirmation
should occupy the same capsule without shifting either neighbor. Try a failed sync and
Retry, watching the button face and label fade together. Compare against
the [light and dark reference renders](../../assets/readme/toasts.jpg).

To run the on-device integration smoke test in `example/integration_test/app_test.dart` against a booted simulator or connected device:

```sh
cd example && flutter test integration_test/app_test.dart -d <device-id>
```

`tool/check.sh` and CI format and analyze it but never run it.

## Research harnesses

Benchmarks, parity fixtures and simulator drivers live in the unpublished
research app under `research/`, which depends on the package and the example by
path and carries the research-only native channels. See the
[research README](../../research/README.md) for every harness command, and run
`flutter analyze` and `flutter test` inside `research/` after changing them.

### Glass stress scenario

Headless tests cannot show what glass costs under load. The stress scenario
runs a fixed script in profile mode on a device (fast flings under the chrome,
nested groups merging, push, pop and back swipes, glass inside filtered and
translucent ancestors, `showCupertinoSheet`, tab bar and slider drags, a
growing composer, chrome over a native web view) and reports per-phase frame
times, missed frames, peak memory and thermal state as JSON. Run it before and
after a change that can affect frame cost, on the same phone, and diff the
reports:

```sh
git checkout <base> && research/probes/stress/run.py --device <iphone-udid> --out artifacts/stress/base
git checkout <head> && research/probes/stress/run.py --device <iphone-udid> --out artifacts/stress/head
research/probes/stress/compare.py artifacts/stress/base/prism_stress_report.json \
  artifacts/stress/head/prism_stress_report.json
```

`compare.py` exits 1 and marks each regression: a build or raster p50, p90 or
p99 more than 10% and 0.5 ms slower, a missed-frame share 2 points higher, or
peak memory 10% higher (all adjustable). `run.py --macos` runs the same script
on the Mac for a quick check; its numbers compare only with other Mac runs.
The [stress README](../../research/probes/stress/README.md) documents the
phases, the report schema, phone preparation and the recorded baselines in
`research/probes/stress/baselines/`.
`research/test/stress_scenario_test.dart` runs the whole script headless and
checks its phase order and effects; keep it passing when you change a phase.

### Device checks

Frame metrics do not show whether glass is drawn in the right place.
`research/probes/device_checks/run.py --device <iphone-udid>` holds each
suspect situation still on a phone (glass inside saveLayer ancestors, a back
swipe held halfway, `showCupertinoSheet` at rest and mid-drag) and screenshots
it; run it before and after a change to the glass passes, layer transforms or
shared captures. The
[device checks README](../../research/probes/device_checks/README.md) lists
the checks and what a failure looks like in each.

## CI

`.github/workflows/ci.yml` runs the quality gate in parallel jobs on `ubuntu-latest`: `Format · Analyze` (both packages, tooling tests, release check, doc links), `Docs · Package` (`dart doc` and publish dry runs), `Tests 0/3`–`2/3` (`flutter test --total-shards 3`, whose coverage the `Coverage` job merges and fails below the `COVERAGE_FLOOR` set in that job), and `Example tests`. The `checks` job requires all of them; together with `ios` and `android` it is a required status check on `main`. The `ios` and `android` builds run only when native files (`Package.swift`, `ios/`, `example/ios/`, `example/android/`), shaders, either pubspec, the example's `pubspec.lock` or the workflow change, and on every push to `main`; skipped, they still satisfy the required checks. `tool/check.sh` runs the same format, analyze and test steps locally; it does not measure coverage, so only CI enforces the floor.
