# Native search role probe (research only)

Measures `Tab(role: .search)` on every iPhone window size. Results:
`research/specs/native_bars_layout.md`. `native_bars_probe` covers the same
scenes and more on a phone.

```sh
cd research/probes/native_search_role_probe
PROBE_BUNDLE=dev.prism.searchroleprobe xcodegen generate
xcodebuild build -project SearchRoleProbe.xcodeproj -scheme SearchRoleProbe \
  -destination "generic/platform=iOS Simulator" -derivedDataPath build CODE_SIGNING_ALLOWED=NO -quiet
./simulators.py ../../../artifacts/native_search_role_probe
./reduce.py cases.json ../../../artifacts/native_search_role_probe/*.jsonl
```

`simulators.py` creates and deletes one simulator per model, two at a time.
`reduce.py` keeps only the frames Liquid Prism lays out. `phone.sh` runs the
probe on a physical phone and streams its records.
