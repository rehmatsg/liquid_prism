# Testing and verification

## Local checks

```sh
./tool/check.sh
flutter pub publish --dry-run
```

`tool/check.sh` runs:
1. `flutter pub get`
2. `dart format --output=none --set-exit-if-changed lib test example/lib example/test`
3. `flutter analyze --fatal-infos` (root and `example/`)
4. `flutter test --timeout=30s` (root and `example/`)
5. `python3 -m unittest discover -s test/tooling -p 'test_*.py'`
6. `python3 tool/release.py check`

## Native iOS checks

```sh
xcodebuild test -scheme liquid_prism-Package -destination 'platform=iOS Simulator,id=<simulator-id>'
pod ipc spec ios/liquid_prism.podspec > /dev/null
cd example && flutter build ios --simulator --debug
```

## Test structure

Tests mirror `lib/src/`:
- `test/core/` — materials, shapes, palette, theme, value equality & non-rebuild guarantees, API surface contract, badges, haptics
- `test/rendering/` — surface fallback, grouping, fill sharing, shadows, transitions, edge blur, spectral dispersion, HDR display, frame budget
- `test/controls/` — buttons, switches, sliders, segmented controls, search fields, gesture ownership, pressable, selection
- `test/navigation/` — scaffold, sliver app bar, navigation title motion/minimization, tab bars, toolbars, scroll edges, refresh, system chrome
- `test/menu/` — native platform interface, wire serialization, fallback menu, menu regions
- `test/tooling/` — developer script and version check tests

## Leak tracking

`test/flutter_test_config.dart` enables `LeakTesting` for every `testWidgets` in the package tests, so a test fails when a notifier, animation, controller or focus node it created is never disposed. Dispose what you create, in `lib/` and in tests, rather than ignoring the leak. The config creates the app-lifetime singletons (`SystemChromeListener.instance`, `PrismDisplay.headroom`, `PrismPlatform.iosVersion`) before tracking starts, because they are never disposed by design. Pass `experimentalLeakTesting: LeakTesting.settings.withCreationStackTrace()` to a failing `testWidgets` to see where a leaked object was created.

## Real renderer verification

Headless widget tests exercise the frosted fallback and do not prove GPU shader output. After renderer or shader changes, run the showcase on a real Impeller simulator or device:

```sh
./tool/run_example.sh <device-id>
```

Hot reload/restart works for Dart changes; stop and rebuild the app after GLSL changes.

## Research harnesses

Benchmarks, parity fixtures and simulator drivers live in the unpublished
research app under `research/`, which depends on the package and the example by
path and carries the research-only native channels. See the
[research README](../../research/README.md) for every harness command, and run
`flutter analyze` and `flutter test` inside `research/` after changing them.

## CI

`.github/workflows/ci.yml` runs the quality gate in parallel jobs on `ubuntu-latest`: `Format · Analyze` (both packages, tooling tests, release check), `Docs · Package` (`dart doc` and publish dry runs), `Tests 0/3`–`2/3` (`flutter test --total-shards 3`) and `Example tests`. The `checks` job requires all of them; together with `ios` and `android` it is a required status check on `main`. The `ios` and `android` builds run only when native files, shaders, either pubspec or the workflow change, and on every push to `main`; skipped, they still satisfy the required checks. `tool/check.sh` remains the single local command covering the same gate.
