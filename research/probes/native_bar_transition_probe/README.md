# Native bar transition and tab section probe

A SwiftUI app (XcodeGen) with a UI-test target. It measures how navigation and
bottom toolbar items move across `NavigationStack` push and pop (issue 139) and
how `TabSection` and `tabViewCustomization` look and behave in a
`.sidebarAdaptable` `TabView` (issue 190). Results are in
`research/specs/native_bar_transition_spec.md` and
`research/specs/native_tab_sections_spec.md`.

## Scenes

`--scene <name>` picks the scene. Navigation scenes push from page A to page B:

| Scene | Page A | Page B |
| --- | --- | --- |
| `same` | trailing share | trailing share |
| `same2` | trailing star, heart | trailing star, heart |
| `swap` | trailing star, heart | trailing star, bell |
| `drop` | trailing star, heart | none |
| `add` | none | trailing star, heart |
| `grow` | trailing star | trailing star, heart |
| `promOne` | trailing prominent checkmark | trailing ellipsis |
| `promSame` | trailing prominent checkmark | trailing checkmark |
| `promLeave` | trailing plus, prominent checkmark | trailing plus |
| `promStay` | trailing plus, prominent checkmark | trailing prominent checkmark |
| `promSwap` | trailing plus, prominent checkmark | trailing ellipsis |
| `leading` | leading xmark | system back button |
| `leadingBoth` | leading xmark, trailing share | back button, trailing share |
| `bottomSame` | bottom folder, spacer, compose | the same |
| `bottomSwap` | bottom folder, spacer, compose | bottom trash, spacer, compose |
| `bottomDrop` | bottom folder, spacer, compose | none |
| `cover`, `sheet` | trailing star, heart; bottom compose | presents a full-screen cover or a sheet |

Tab scenes: `sections` (no customization), `sectionsCustom` (with
`tabViewCustomization`), `sectionsHidden` (`defaultVisibility(.hidden)` on one
tab).

Tab-switch scenes, `tab-<case>`, are a two-tab `TabView` (Alpha, Beta), each tab
its own `NavigationStack`, whose bars differ as `TabBarCases` in
`Sources/TabBarsScene.swift` lists: titles (inline, large, none, subtitle, title
menu, principal view, long), leading buttons, trailing actions (single, grouped,
split into separate glass groups by a fixed spacer, text, prominent) and a
bottom toolbar. `TabBarsTests` taps Beta and then Alpha (`Switch`), or first
scrolls Alpha (`SwitchScrolled`). Other flags: `--dark`, `--plain` (a flat grey page), `--large` (large titles), `--lockSongs`
(`customizationBehavior(.disabled)` on one tab), `--reset` (clears the stored
customization), `--startB`.

## What the app records

- `Documents/samples/<scene>-<run>.jsonl`: one JSON line per display frame.
  Each view outside scroll content gets a serial id; its class, symbol name,
  text and parent are written the first time it is seen. Every frame lists id,
  presentation frame in window points and the product of the presentation
  opacities of the view and its ancestors. Touches (from a passive gesture
  recognizer on the window), path changes and appear events are in `ev`.
- `Documents/samples/snap-<scene>-<run>-<n>.json`: a full dump of every visible
  view (fonts, colours, symbols, frames) each time the Darwin notification
  `dev.prism.bartransition.snap` is posted. The tab tests post it; from a shell,
  `xcrun simctl spawn <udid> notifyutil -p dev.prism.bartransition.snap`.
- The `TabViewCustomization` value, JSON-encoded, in the `customization` event
  and in `customization-<run>.json` whenever the binding changes.

## Running

Use a throwaway simulator on the iOS 27.0 runtime, never a shared one.

```sh
xcrun simctl create prism-bars-phone com.apple.CoreSimulator.SimDeviceType.iPhone-17-Pro com.apple.CoreSimulator.SimRuntime.iOS-27-0
xcrun simctl boot <udid>
PRISM_SIMULATOR_ID=<udid> research/probes/build.sh research/probes/native_bar_transition_probe
VIDEO=1 PRISM_SIMULATOR_ID=<udid> research/probes/native_bar_transition_probe/run.sh \
  artifacts/native_bar_transition_probe/part1 "same swap drop" "Push Pop SwipeComplete SwipeHalf SwipeCancel"
CLASS=TabSectionsTests PRISM_SIMULATOR_ID=<ipad-udid> research/probes/native_bar_transition_probe/run.sh \
  artifacts/native_bar_transition_probe/part2 "sectionsCustom" "Rest Sidebar Edit EditFlow"
```

`run.sh` takes `APP_ARGS` (extra launch arguments), `SUFFIX` (output name
suffix) and `VIDEO=1` (`simctl recordVideo` per scene). Swipe tests press at
x = 1, drag at 160 pt/s to 62 %, 50 % or 35 % of the width, hold 1.5 s and
release.

## Analysis

```sh
python3 research/probes/native_bar_transition_probe/analyze.py <run.jsonl> [--fit] [--csv out.csv]
python3 research/probes/native_bar_transition_probe/finger.py <swipe-run.jsonl> [step]
```

`analyze.py` prints, for every glass capsule, symbol image view and title
label, its first and last frame, extremes, and when it started and stopped
changing, relative to the trigger and to the start of the page slide. `--fit`
grid-fits a damped spring to each property that changes. `finger.py` prints the
finger, page card, page underneath, dimming opacity and capsule frames during an
interactive back swipe, and fits the motion after release.

```sh
CLASS=TabBarsTests PRISM_SIMULATOR_ID=<udid> research/probes/native_bar_transition_probe/run.sh \
  artifacts/native_tab_bars/rest "tab-title-large-none tab-act-split" "Switch"
python3 research/probes/native_bar_transition_probe/tab_switch.py <run.jsonl> [...]
```

`tab_switch.py` lists, for each tab tap, every bar element visible before or
after it, with both end states, and says whether it animated (with timing and
travel) or swapped on one frame.

```sh
python3 research/probes/native_bar_transition_probe/fit_flight.py \
  artifacts/native_bar_transition_probe/part1 [--reduced-grow <dir>] \
  [--phone <swap-manual.jsonl>] [--tables out.dart]
```

`fit_flight.py` reproduces the fits Prism's toolbar flight uses (the table
"Fits used by Prism's flight" in the spec and the `bar*` springs in
`NativeMotion`): it least-squares fits springs and the bulge pulse to named
tracks of the part 1 runs, timed from the page card's first movement.
`--tables` writes the native reference tables that
`test/navigation/toolbar_flight_motion_test.dart` compares against; paste them
over the tables there after a new capture. It also fits the share of an
interactive swipe that a persisting capsule and its glyph follow (from the
`grow` swipe runs); `--reduced-grow` adds the Reduce Motion `grow` capture and
`--phone` prints the trailing capsule against the page card during the swipes
of a hand capture. Track ids such as `v27` belong to those particular runs.

The presentation layer is occasionally missing for one frame; such frames show
a view at a parent-relative position (for example x 19.7 for a glyph that sits
at x 350). Ignore single-frame outliers.
