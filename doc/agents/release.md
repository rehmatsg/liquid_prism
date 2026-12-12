# Releases and packaging

## Releasing

`pubspec.yaml` holds the version. `ios/liquid_prism.podspec` and the install snippet in `README.md` (a pub.dev constraint `liquid_prism: ^X.Y.Z` or a git `ref: vX.Y.Z`) mirror it, and `CHANGELOG.md` keeps one `## X.Y.Z` section per release with pending notes under `## Unreleased`.

1. Add notes under `## Unreleased` in `CHANGELOG.md` as changes merge.
2. In a release PR, run `python3 tool/release.py bump X.Y.Z`. It moves the pending notes under `## X.Y.Z` and updates the pubspec, podspec, README install snippet and README image tags. The README images on `main` resolve once the tag is pushed.
3. After that PR merges, tag the merge commit and push only the tag: `git tag vX.Y.Z && git push origin vX.Y.Z`.

Pushing the tag runs `.github/workflows/release.yml`:

- `verify` checks the tag against the pubspec, podspec, README and changelog (`tool/release.py check --tag`), then requires passing CI for the tagged code (`tool/release_ci_gate.sh`). When the tagged tree matches the head of the pull request that produced it, that pull request's checks must have passed; otherwise it waits for the CI run on the tagged commit. It installs no Flutter and finishes in seconds after a normal release PR.
- `publish` uploads to pub.dev through OIDC. It runs only when the repository variable `PUBLISH_TO_PUB_DEV` is `true`, and needs automated publishing enabled on pub.dev with the tag pattern `v{{version}}`. `dart-lang/setup-dart` only configures the OIDC token; the Flutter step that follows puts Flutter's own Dart first on `PATH`, and `flutter pub publish` uploads. Automated publishing works only for a package that already exists, so publish the first version by hand with `flutter pub publish`.
- `github-release` creates the GitHub release from that version's changelog section. A version with a `-` suffix is marked as a prerelease.
- `docs` deploys the API docs to GitHub Pages when the repository variable `DEPLOY_API_DOCS` is `true`, for full releases only.

`tool/check.sh` runs `tool/release.py check`, so version drift fails every PR, and `tool/release.py check` fails when the README pins no version.

## Merge gate

The CI `checks` job is the required status. It needs every quality job to pass, and the `ios` and `android` jobs to pass or to have been skipped by the native change filter. The `ios` job runs the Swift unit tests through the root `Package.swift`, validates the podspec, and builds the example for the iOS simulator. That build uses Flutter's Swift Package Manager integration, so it compiles the plugin's own `ios/liquid_prism/Package.swift` with the Flutter-importing sources the root manifest excludes.

## Package archive

Run `flutter pub publish --dry-run` from the repository root. The archive holds `lib/`, `shaders/`, the plugin's iOS sources, manifest and podspec, the consumer docs in `doc/`, `skills/`, licenses, `THIRD_PARTY_NOTICES.md`, and the pub.dev example `example/lib/main.dart`. `.pubignore` keeps out everything else:

- maintainer material: `AGENTS.md`, `doc/agents/`, `research/`, `tool/`, `test/`, `.github/`, the root `Package.swift` and the Swift tests;
- `assets/`, which holds only README images; the README links them with absolute `raw.githubusercontent.com` URLs at the release tag so they render on pub.dev, and `tool/release.py check` rejects one pinned to `main` or another version;
- the rest of `example/`: the showcase app, its assets and the example's pubspec.

`skills/liquid-prism/` stays published: coding agents in consuming apps read it from the pub cache, matched to the version the app resolves.

`tool/check_doc_links.py` (run by `tool/check.sh`) fails when a relative link in published Markdown points at a file outside the archive. Link such files with an absolute GitHub URL on `main`.

The package declares iOS through `LiquidPrismPlugin` and Android through the Dart-only `PrismAndroidPlugin`, so pub.dev lists both. Other platforms are not declared.
