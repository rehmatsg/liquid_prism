# Contributing to Liquid Prism

## Prerequisites

- **Flutter 3.50+** and **Dart 3.14+**
- macOS with Xcode for iOS builds and Swift unit tests

## Local Verification

Run the full check suite before opening a pull request:

```sh
./tool/check.sh
```

`tool/check.sh` verifies formatting, strict static analysis (`--fatal-infos`) for both the package and `example/`, Dart/Flutter tests, tooling tests, and version alignment.

For platform builds and Swift unit tests:

```sh
xcodebuild test -scheme liquid_prism-Package -destination 'platform=iOS Simulator,name=iPhone 17'
pod ipc spec ios/liquid_prism.podspec > /dev/null
cd example
flutter build ios --simulator --debug
flutter build apk --debug
```

Renderer or shader changes should also be exercised on a real Impeller simulator or device; headless widget tests exercise the frosted fallback and cannot certify shader output.

## Issues & Labels

Open issues with one of the templates: **Bug report**, **Feature request**, or **Tracked task** for planned work that fits in one pull request. Larger work gets a tracking issue whose sub-issues are tracked tasks.

Every triaged issue carries one type label, one priority label, and at least one area label.

| Group | Labels |
|---|---|
| Type | `bug`, `enhancement`, `accessibility`, `performance`, `documentation`, `task`, `tracking` |
| Priority | `P1` user-visible bug or accessibility barrier · `P2` robustness, performance, or accessibility improvement · `P3` nice to have |
| Area | `area: rendering`, `area: shaders`, `area: controls`, `area: navigation`, `area: menus`, `area: theme`, `area: testing`, `area: ci`, `area: example` |
| Platform | `platform: ios`, `platform: android` |
| Status | `needs triage`, `needs investigation` (needs a device run first), `needs design`, `needs decision`, `good first issue`, `help wanted` |

Work on an issue starts once it has a priority label. Comment on it before you start so nobody duplicates the work.

## Public API & Stability Policy

Starting with `1.0.0`, Liquid Prism follows [Semantic Versioning](https://semver.org):

- **Public entry points**:
  - `package:liquid_prism/liquid_prism.dart` — core consumer widgets, styles, theme, and native menus.
  - `package:liquid_prism/primitives.dart` — low-level optical, pressable, edge-blur, and system-chrome building blocks.
  - `package:liquid_prism/testing.dart` — test fakes, global state resets, and simulated iOS chrome helpers.
  - `lib/src/` is private implementation detail and not covered by SemVer guarantees.
- **Patch (`2.0.x`)**: bug fixes, performance improvements, and internal refactors with no breaking API changes.
- **Minor (`2.x.0`)**: backwards-compatible additions (new widgets, optional style fields, non-breaking behaviors).
- **Major (`3.0.0`)**: breaking API removals or signature changes. Deprecations are marked with `@Deprecated('... Will be removed in 3.0.0.')` for at least one minor release before removal.
- **Widget vs. style separation**: keep widget constructors focused on semantic and behavioral inputs; visual, geometry, optical, motion, and haptic overrides belong in immutable `Prism*Style` classes that implement `==`, `hashCode`, `copyWith`, and `merge`.

## Code Style

- Single quotes, sorted imports, strict typing (`strict-casts`, `strict-inference`, `strict-raw-types`), and zero analyzer infos.
- No inline `//` comments in Dart, Swift, or GLSL; keep only third-party license attribution headers and Swift `// swift-tools-version:` directives. Document public APIs, and only public APIs, with `///` dartdocs; a dartdoc may be as long as it needs to be, including code samples.
- Format all Dart code with `dart format`.

## Commits & Releases

Pull request titles must follow [Conventional Commits](https://www.conventionalcommits.org):

- `feat:` / `feat(scope):` for a backwards-compatible feature
- `fix:` / `fix(scope):` for a bug fix
- `feat!:` or a `BREAKING CHANGE:` footer for a breaking change
- `perf:`, `refactor:`, `docs:`, `test:`, `ci:`, `build:`, `chore:`

Add a line for user-visible changes under `## Unreleased` in `CHANGELOG.md`.

Releases start from a version tag:
1. A release PR runs `python3 tool/release.py bump X.Y.Z`, which moves the pending changelog notes under the new version and updates `pubspec.yaml`, `ios/liquid_prism.podspec` and the README install ref.
2. A maintainer tags the merged commit and pushes the tag (`git tag vX.Y.Z && git push origin vX.Y.Z`).
3. The Release workflow verifies the versions, runs the checks, and creates the GitHub Release from the changelog section. See [doc/agents/release.md](https://github.com/rehmatsg/liquid_prism/blob/main/doc/agents/release.md).
