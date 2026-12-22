# Native tab bar roles, minimize, bottom accessory and search tab

Measured on 2026-12-08 for issues #189 (prominent tab) and #138 (minimize,
bottom accessory, search tab). The resting four-tab bar itself is in
`native_tab_bar_spec.md` and is not re-measured here, except where a role
changes it.

## What was captured

| | iPhone | iPhone Duo |
| --- | --- | --- |
| Device | iPhone 17 Pro simulator | iPhone Duo simulator, folded |
| OS | iOS 27.0 (24A434) | iOS 27.1 (24A94232) |
| Window | 402 × 874 pt, 3x | 466 × 678 pt, 3x, right safe area 84 |
| Physical | none | the owner's iPhone Duo (iPhone19,4), iOS 27.2.1 (24B91034), folded |
| Text size | Large (default) | Large (default) |
| Appearance | light, and dark where noted | light |

Portrait only. The open (unfolded) Duo could not be captured: the phone stayed
folded; see "Not measured". Every number below comes from these captures. Points are window
coordinates, `(x, y, width, height)`.

## Method

Probe: `research/probes/native_tab_roles_probe` (XcodeGen, SwiftUI app plus an
XCUITest target). Launch arguments choose the scene:

| Argument | SwiftUI API |
| --- | --- |
| (always) | `TabView(selection:)` with `Tab("Home", systemImage: "house", value: 0)`, `Library` (`books.vertical`), `Browse` (`square.grid.2x2`), `Settings` (`gearshape`); each page is a `NavigationStack` with an inline title over a `ScrollView` of 80 coloured 64 pt rows |
| `--tabs 3` | first three ordinary tabs only |
| `--prominent` | adds `Tab("Add", systemImage: "plus", value: 10, role: .prominent)` |
| `--search` | adds `Tab(value: 20, role: .search)`; its page has `.searchable(text:isPresented:)` on its own `NavigationStack` |
| `--search --searchOnTabView` | `.searchable(text:isPresented:)` on the `TabView` instead |
| `--search --searchOnTabView --searchActivation` | plus `.tabViewSearchActivation(.searchTabSelection)` |
| `--min onScrollDown` (`onScrollUp`, `automatic`) | `.tabBarMinimizeBehavior(_:)` |
| `--accessory` | `.tabViewBottomAccessory { … }` with a `music.note` image, a text that prints `@Environment(\.tabViewBottomAccessoryPlacement)`, and a `play.fill` button |
| `--dark` | `.preferredColorScheme(.dark)` |

A `CADisplayLink` in the app records, every frame (60 Hz on the simulator),
the presentation-layer window frame and effective opacity of every view in the
lower 70 % of the screen and in the right rail, plus the content scroll
offset, the SwiftUI safe-area insets of the page, the keyboard frame, the
selection and the accessory placement. It also writes full hierarchy dumps
1.5 s after each state change. XCUITest performs the taps and drags and writes
screenshots, `app.debugDescription` and uptime markers. `summarize.py`,
`track.py` and `pixels.py` read the dumps, frame logs and screenshots.

View names used below are UIKit's own classes, read for measurement only:
the housing is `_UITabBarItemPlatterView`, the trailing circle is a
`_UITabBarItemPlatterView` inside `_UITabBarAuxiliaryView`, the selection pill
is `_UILiquidLensView`, the minimized tab is `_UITabBarPlatterView`, the
accessory is `_UITabAccessoryContainer`, the bottom search field is
`_UITabHostedSearchContainer`.

Captures are in `artifacts/native_tab_roles_probe/iphone/<case>` and
`artifacts/native_tab_roles_probe/duo-sim/<case>`; each case has `frames.jsonl`,
`dump-*.json`, screenshots, `*-markers.txt` and `*-ax.txt`.
`iphone/minimize-prominent-light/video.mp4` is a screen recording of the
minimize and restore cycle.

## iPhone: resting geometry

Home selected, light. Content safe area in every resting case without an
accessory: top 116, bottom 83 (top 168 when `.searchable` is on the `TabView`,
which also puts a search field under every tab's title).

| Element | 4 tabs | 4 tabs + prominent | 4 tabs + search in bar | 4 tabs + search with activation | 3 tabs + prominent + search |
| --- | --- | --- | --- | --- | --- |
| Housing | 21, 791, 360 × 62 | 21, 791, 290 × 62 | 21, 791, 360 × 62 | 21, 791, 290 × 62 | 21, 791, 290 × 62 |
| Tab buttons | 98 × 54 | 76 × 54 | 77 × 54 | 76 × 54 | 76 × 54 |
| Button x | 25, 109.67, 194.33, 279 | 25, 93.67, 162.33, 231 | 25, 93.75, 162.5, 231.25, 300 | 25, 93.67, 162.33, 231 | 25, 93.67, 162.33, 231 (Search is the 4th) |
| Pitch | 84.67 | 68.67 | 68.75 | 68.67 | 68.67 |
| Selection pill | 25, 795, 98 × 54 | 25, 795, 76 × 54 | 25, 795, 77 × 54 | 25, 795, 76 × 54 | 25, 795, 76 × 54 |
| Trailing circle | none | 319, 791, 62 × 62 (`plus`) | hidden, 326, 798, 48 × 48, opacity 0 | 319, 791, 62 × 62 (`magnifyingglass`) | 319, 791, 62 × 62 (`plus`) |

- The circle is the housing's height (62), shares its vertical centre (822),
  keeps the 21 pt right margin and sits 8 pt after the housing. The housing
  shrinks by 70 (62 + 8) and the tabs re-pitch inside it.
- The circle shows the icon only. Its `Add` label exists but has zero size and
  opacity 0. `plus` is 25 × 23 at 337.67, 810.33; `magnifyingglass` 28 × 26.67.
- A plain `.search` tab (no activation modifier) is an ordinary fifth item with
  a "Search" label. A hidden 48 pt circle is reserved for it and is used only
  when the bar is minimized (below).
- With both roles, `.prominent` takes the circle and the search tab is an
  ordinary bar item.
- 4 ordinary tabs + search + prominent (six tabs): the bar shows Home,
  Library, Browse, Settings and a "More" (`ellipsis`) item, 77 × 54 each, and
  no circle. Neither Add nor Search is on the bar.
- Labels: SF UI 10 pt, medium in the unselected copy and semibold in the
  selected copy, 12 pt high at y 830. Selected and unselected
  copies are separate views (`SelectedContentView` and `ContentView`), as in
  `native_tab_bar_spec.md`.

## iPhone: colours

`tintColor`/`textColor` read from the views, and rendered pixels sampled from
the screenshots with `pixels.py`.

| Item | Light | Dark |
| --- | --- | --- |
| Unselected icon and label (property) | 0, 0, 0 | 255, 255, 255 |
| Selected icon and label (property) | 0, 136, 255 | 0, 145, 255 |
| Prominent `plus`, not selected (property) | 0, 0, 0 at launch | 255, 255, 255 |
| Prominent `plus`, selected (property) | 0, 136, 255 | 0, 145, 255 (screenshot) |
| Minimized tab icon (property) | 0, 136, 255 | 0, 145, 255 |

- After leaving the Add tab, the `plus` image's `tintColor` reads
  60, 60, 67, 0.60, but its rendered ink stays black (darkest pixel 10, 0, 0),
  the same as at launch. Use the rendered value.
- The minimized tab keeps the selected tint in both appearances (rendered
  0, 125, 240 in light). Dark unselected icons are white, never black.
- The circle's glass does not change colour when the prominent tab is selected;
  only the glyph turns to the tint.

## iPhone: prominent tab (`--prominent`)

Captured with `testProminentTap` in `iphone/prominent-tap-light`.

- Tapping Add selects it (`selection` becomes 10; accessibility gains
  `Selected`). The Add page is shown like any tab.
- The pill does not travel to the circle. It stays at the previous tab and
  fades from opacity 1 to 0 in 0.23 s, starting when the selection changes.
- On touch-down the glyph drops to opacity 0.2. When selected it turns to the
  tint and scales from 25 × 23 up to 31.2 × 28.7 (1.25x) about 0.03 s later,
  undershoots to 23.3 × 21.4 (0.93x) at 0.23 s and settles at 25 × 23 after
  about 0.6 s.
- A second tap (from Library) also scales the circle platter: 62 → 75.6 (1.22x)
  at selection, 58.4 (0.94x) 0.2 s later, settled after about 0.6 s.
- Leaving Add for Library: the pill appears at Library already lifted,
  opacity 0 → 1 in about 0.15 s at 92.9 × 69.3, and settles to 76 × 54 about
  0.38 s after the selection change.
- Accessibility: `Button`, label "Add", inside the "Tab Bar" element, frame
  319, 791, 62 × 62; `Selected` when selected. Image label "add".

## iPhone: search tab

### Plain search tab (`--search`, `--search --searchOnTabView`)

`iphone/search-tap-light`, `iphone/search-tabview-light`.

- Tapping Search selects it as an ordinary bar item; the pill moves to it
  (300, 795, 77 × 54). The bar does not collapse and no keyboard appears.
- The search field is in the navigation bar (`UISearchBarTextField`
  16, 116, 370 × 42). Tapping it moves it into the title row
  (16, 62, 315 × 44) with a 44 × 44 close button at 342, 62; the keyboard
  (0, 546, 402 × 328) covers the tab bar, which stays in place underneath.
  Content safe area bottom becomes 328.

### Search with `.tabViewSearchActivation(.searchTabSelection)`

`iphone/search-activation-light` (the second, warm activation is used for
timing; the first one stalled the app's main thread for up to 1.1 s on one run
while the simulator keyboard loaded).

| State | Element | Frame |
| --- | --- | --- |
| Rest | Housing, circle | 21, 791, 290 × 62; 319, 791, 62 × 62 |
| Active | Bottom search container | 8, 490, 386 × 48 |
| Active | Search field platter | 8, 490, 330 × 48 |
| Active | Close (`xmark`) platter | 346, 490, 48 × 48 |
| Active | Collapsed selected tab | 28, 798, 48 × 48 (under the keyboard) |
| Active | Keyboard | 0, 546, 402 × 328 |
| Active | Content safe area | top 62, bottom 328 |

- Order of events on tap: the circle press-scales 62 → 74.6 (1.20x); 0.28 s
  after the test's tap marker the selection becomes 20, `isPresented` becomes true and
  the keyboard frame is posted. In the same frame the selected tab becomes a
  48 pt circle at 28, 798 and the search container appears in the bar row at
  88, 798 (about 246 × 48), between that circle and the right margin.
- The container then rises with the keyboard from y 798 to y 490 in about
  0.5 s, widening to 386 and moving to x 8. It settles 8 pt above the
  keyboard with 8 pt side margins; field and close button are 8 pt apart.
- The housing and circle stay in the hierarchy at full opacity until about
  0.45 s after the selection change and are then removed.
- Close: the close platter press-scales 48 → 55; the keyboard hides at once
  and the housing returns to the hierarchy; the selection goes back to the
  previously selected tab (0), not to Search. The field and close button drop
  to the bar row in about 0.4 s and end at 88, 798, 219 × 48 and 259, 798,
  48 × 48 (the close button over the field's trailing end); both are removed
  about 0.85 s after the press, leaving the resting bar and circle.
- Accessibility at rest: `Button`, label "Search", 319, 791, 62 × 62.

## iPhone: minimize (`--min onScrollDown`)

`iphone/minimize-down-light`, `minimize-steps-light`, `minimize-slow-light`,
`minimize-prominent-light` (with video).

| Element | Minimized frame |
| --- | --- |
| Selected tab (icon only, no label) | 28, 798, 48 × 48 |
| Its icon (`house.fill`) | 35.33, 808, 33.33 × 28 |
| Selection pill | 28, 798, 48 × 48 |
| Prominent circle | 326, 798, 48 × 48 (`plus` stays 25 × 23) |
| Plain search tab | 326, 798, 48 × 48 (leaves the bar) |
| Search tab with activation | 326, 798, 48 × 48 |
| Content safe area | bottom 83 (unchanged) |

- The minimized tab and the trailing circle keep the resting circle's centre
  line (y 822); the trailing circle keeps its centre x (350). Both circles are
  28 pt from their screen edge.
- Trigger: about 65 pt of scrolling within one drag. A 60 pt/s drag minimized
  at offset −51.3 from the resting −116 (64.7 pt); a fast swipe between 52 and
  70 pt. Eight separate 10 pt drags (70 pt in total) did not minimize. It
  fires while the finger is still down.
- Restore: tapping the minimized tab; the status-bar scroll-to-top (restores
  when the scroll starts, not when it reaches the top); and scrolling back
  until the content reaches its top edge. A scroll back that stops short of
  the top does not restore.
- Correction: the simulator's scripted XCUITest drags back to the top
  (offset −116) and a 245 pt fling back left the bar minimized. A hand scroll
  on the phone restores at the top (see "Minimize by hand"), and so does Apple
  Music, so the scripted result is treated as an artefact of the scripted
  gesture and is not used.
- Tapping the minimized prominent circle selects Add and restores the bar. Tapping
  the minimized plain search circle selects Search and restores the bar with
  Search back in it, selected. Tapping the minimized activation search circle
  restores the bar and then opens the bottom search field and keyboard about
  0.8 s later.
- Accessibility while minimized: `Button`, label "Home", value "Collapsed",
  `Selected`, 48 × 48.

Transition (frame log; the video is an approximate check, `recordVideo`
writes a variable frame rate):

- During any content drag the housing presentation scales down about its
  centre and springs back on release: to 357.1 × 61.5 (0.992x) on 20 pt/s
  drags, to about 345.5 × 59.5 (0.96x) on fast swipes. The accessory scales
  with it.
- When minimizing starts, the 48 pt tab circle appears at 46.1 × 46.1
  (centred on the selected tab's icon) and grows to 48 × 48 in 0.25 s. In the
  video the housing contracts towards its leading end around the selected
  tab, unselected items fading, in about 0.1 to 0.15 s. With a prominent tab
  a new 48 pt circle appears at 46.1 × 46.1 centred on the 62 pt one and grows
  to 48 in the same 0.25 s; the 62 pt circle stays in the hierarchy until the
  housing is removed.
- The housing view keeps its full frame and opacity 1 in the hierarchy and is
  removed about 0.8 s after the circle appears; its visual collapse is not
  expressed as a frame change.
- Restore by tap: the tab circle press-scales 48 → 61.4, the housing returns
  to the hierarchy at full size within one frame, and in the video expands
  from the leading circle to its full width in about 0.12 s with items fading
  in. The circle settles through 44.2 and is removed about 0.8 s after the tap.

`--min onScrollUp`: minimizes after about 64 pt of upward scrolling in one drag
(offset 273.7 → 209.3); scrolling down does not restore.
`--min automatic` and no modifier: the bar never minimized in this fixture.

## iPhone: bottom accessory (`--accessory`)

`iphone/accessory-min-light`, `accessory-prominent-min-light`,
`accessory-prominent-min-dark`.

| State | Accessory frame | Placement | Content safe area bottom |
| --- | --- | --- | --- |
| Rest, 4 tabs | 21, 735, 360 × 48 | `expanded` | 139 |
| Rest, 4 tabs + prominent | 21, 735, 360 × 48 | `expanded` | 139 |
| Minimized, 4 tabs | 90, 798, 284 × 48 | `inline` | 83 |
| Minimized, 4 tabs + prominent | 90, 798, 222 × 48 | `inline` | 83 |

- At rest the accessory spans the whole bar group, housing plus circle
  (21 to 381), 8 pt above it.
- Minimized it sits in the bar row, 14 pt after the tab circle (76 → 90), and
  ends 28 pt from the right edge, or 14 pt before the prominent circle
  (312 → 326). Its height stays 48.
- The placement switches to `inline` in the same frame the tab circle appears;
  the safe-area bottom drops to 83 within about 0.07 s. The accessory moves from
  its expanded frame to the inline one in about 0.33 s, overshooting by about
  1.6 pt down and 2.6 pt right before settling.
- Tapping the prominent circle while minimized selects Add and restores the
  bar; the accessory returns to 21, 735, 360 × 48 and `expanded`.
- Dark: the accessory text and `music.note` are white; the play button is the
  tint.
- With search activation (`--accessory --search --searchOnTabView
  --searchActivation`, captured later the same day): opening search keeps the
  accessory `expanded` and moves it to 28, 742, 346 × 48, 8 pt above the
  48 pt bar row, under the keyboard; safe area bottom 132 until the keyboard
  takes over. See `native_tab_roles_motion_spec.md`, "Bottom accessory".

## iPhone Duo (folded simulator)

`duo-sim/<case>`. The tab bar is the vertical rail in the right safe area
(`native_adaptive_layout.md`): capsule 48 wide at x 394, tab buttons 44 × 58
at a 50 pt pitch, labels not shown.

| Element | 4 tabs | 4 + prominent | 4 + search in rail | 4 + search with activation | 4 + prominent + search |
| --- | --- | --- | --- | --- | --- |
| Rail capsule | 394, 442, 48 × 212 | 394, 382, 48 × 212 | 394, 392, 48 × 262 | 394, 382, 48 × 212 | 394, 332, 48 × 262 |
| Circle | none | 394, 606, 48 × 48 (`plus`) | hidden, 415, 606, 48 × 48, opacity 0 | 394, 606, 48 × 48 (`magnifyingglass`) | 394, 606, 48 × 48 (`plus`) |

- The circle is the rail's width (48), sits under the rail with a 12 pt gap,
  and takes the rail's old bottom (654); the rail moves up by 60.
- With both roles the prominent tab takes the circle and the search tab is the
  last rail item; with four ordinary tabs the rail holds five items and there
  is no "More" item.
- Tapping Add selects it; the pill goes to opacity 0 in place, as on iPhone (not timed on the Duo).
- Plain search tab: tapping it selects it in the rail (pill at 396, 594);
  no search field is visible (the navigation search field has zero height).
- Search with activation: the search container appears at the circle's row
  (28, 606, 414 × 48) and rises with the keyboard (0, 374, 466 × 304) to
  24, 318, 418 × 48: field 24, 318, 362 × 48 and close button 394, 318,
  48 × 48, in the rail's column, 8 pt above the keyboard. The rail stays
  visible. Content safe area bottom 304.
- `.tabBarMinimizeBehavior(.onScrollDown)`: no effect. A 300 pt swipe left the
  rail and circle unchanged and the accessory `expanded`.
- Bottom accessory: 50, 606, 290 × 48 in the content column at the circle's
  row, placement `expanded`, content safe area bottom 72 (the accessory's top).
  It never became `inline`. With search activation, opening search moves it
  up to 50, 550, 290 × 48, 8 pt above the circle's row, still `expanded`;
  safe area bottom 128 until the keyboard's 304.

## iPhone Duo, physical (folded during capture)

`duo-phone-folded/<case>`, iOS 27.2.1 (24B91034). Requested as the open posture, but
the phone was folded for the whole session: `devicectl device info displays`
reported the 1398 × 2034 px display (`LCD`, 987-654-321) active and the
2007 × 2853 px one inactive, before, during and after the runs, and every
dump reports a 466 × 678 pt window with right safe area 84. These are
therefore folded-posture values on real hardware, not open-posture values.

The probe was built as `dev.rehmatsg.liquidPrismExample` and installed over the
research app (left installed). Scenes are self-driving (`--auto`): XCUITest was
not used, so nothing that needs a finger (scroll-to-minimize, tapping the
close button) was captured. Screenshots were checked; none shows a
notification banner.

| Element | 4 tabs | 4 + prominent | 4 + search in rail | 4 + search with activation | 3 + prominent + search | 4 + prominent + search |
| --- | --- | --- | --- | --- | --- | --- |
| Rail capsule | 394, 442, 48 × 212 | 394, 382, 48 × 212 | 394, 392, 48 × 262 | 394, 382, 48 × 212 | 394, 382, 48 × 212 | 394, 332, 48 × 262 |
| Circle | none | 394, 606, 48 × 48 | hidden, 415, 606, opacity 0 | 394, 606, 48 × 48 | 394, 606, 48 × 48 | 394, 606, 48 × 48 |

- Every resting frame equals the folded simulator's (iOS 27.1).
- Selecting Add (programmatic `selection = 10`): the pill goes to opacity 0 in
  place (396, 384); selecting Library afterwards shows it at 396, 434.
- Selecting the plain search tab: pill at 396, 594, navigation search field of
  zero height, as in the simulator.
- Selecting the search tab with `.searchTabSelection` activation
  programmatically also activates search: keyboard 0, 413, 466 × 265; search
  container 24, 357, 418 × 48 (field 24, 357, 362 × 48, close 394, 357,
  48 × 48), 8 pt above the keyboard; the rail stays; the circle goes to
  opacity 0; content safe area top 24, bottom 265.
- Setting `isPresented = false` from code (instead of the close button)
  hides the keyboard but keeps Search selected and leaves the field in the
  circle's row: 28, 606, 414 × 48 (the field spans from x 28 into the rail
  column); the rail pill stays hidden. Content safe area bottom 72.
- Bottom accessory with a prominent tab: 50, 606, 290 × 48, `expanded`, content
  safe area bottom 72, as in the simulator.
- Dark: unselected rail icons and `plus` are white (255, 255, 255), the
  selected copy 0, 145, 255.

## iPhone Duo, physical, open in portrait

`duo-phone-open-portrait/<case>`, the same phone, iOS 27.2.1 (24B91034),
669 × 951 pt window at 3x, the 2007 × 2853 px display active. Content safe
area at rest: top 82, bottom 83, leading and trailing 0. Same self-driving
scenes as the folded run, so nothing that needs a finger was captured.

Open in portrait the tab bar is a horizontal bottom bar, not a rail. The bar
group is 400 wide and centred (x 134.67 to 534.67), 21 pt above the bottom
edge, the same heights as on the iPhone.

| Element | 4 tabs | 4 + prominent | 4 + search in bar | 4 + search with activation | 3 + prominent + search | 4 + prominent + search |
| --- | --- | --- | --- | --- | --- | --- |
| Housing | 134.67, 868, 400 × 62 | 134.67, 868, 330 × 62 | 134.67, 868, 400 × 62 | 134.67, 868, 330 × 62 | 134.67, 868, 330 × 62 | 134.67, 868, 330 × 62 |
| Tab buttons | 108 × 54 | 94 × 54 | 94 × 54 | 94 × 54 | 94 × 54 | 80.4 × 54 |
| Pitch | 94.67 | 76 | 74.5 | 76 | 76 | 60.4 |
| Trailing circle | none | 472.67, 868, 62 × 62 | hidden, 600, 875, 48 × 48, opacity 0 | 472.67, 868, 62 × 62 | 472.67, 868, 62 × 62 (`plus`) | 472.67, 868, 62 × 62 (`plus`) |

- The circle is 62 × 62, 8 pt after the housing, as on the iPhone. The group
  keeps its 400 pt width: the housing shrinks by 70 and the tabs re-pitch.
- Four ordinary tabs plus search plus prominent show all five items in the
  housing and the circle. There is no "More" item.
- Selecting Add from code: the pill goes to opacity 0 in place
  (138.67, 872, 94 × 54) and the `plus` takes the tint (0, 136, 255).
  Selecting Library afterwards shows the pill at 214.67, 872.
- Plain search tab selected: the pill moves to it (436.67, 872, 94 × 54). The
  search field is in the navigation bar row (285, 26, 240 × 44). The bar does
  not collapse.
- Search with `.tabViewSearchActivation(.searchTabSelection)`, selected from
  code: keyboard 0, 624, 669 × 327. The selected tab becomes a 48 pt circle at
  21, 875. The search field is 60.21, 568, 492.33 × 48 with a 48 pt close
  button at 560.79, 568, 8 pt above the keyboard and 8 pt apart, centred as a
  548.58 pt group. The housing and the 62 pt circle go to opacity 0. Content
  safe area bottom 327.
- Setting `isPresented = false` from code: the keyboard hides and Search stays
  selected. The field drops to the bar row at 229, 875, 406 × 48, ending 34 pt
  from the trailing edge, with the 48 pt tab circle still at 21, 875 and the
  close button at opacity 0. The housing stays hidden.
- Bottom accessory with a prominent tab: 134.67, 812, 400 × 48, `expanded`,
  the bar group's width, 8 pt above it. Content safe area bottom 139.
- Dark: unselected icons and the `plus` are white (255, 255, 255); the
  selected copy is 0, 145, 255.

### Minimize by hand (open, portrait)

`duo-phone-open-portrait/minimize-hand-light`: `--min onScrollDown --accessory
--prominent`, scrolled by the owner's finger while the app logged frames.

| Element | At rest | Minimized |
| --- | --- | --- |
| Housing or selected tab | 134.67, 868, 330 × 62 | 134.67, 875, 48 × 48 |
| Prominent circle | 472.67, 868, 62 × 62 | 486.67, 875, 48 × 48 |
| Accessory | 134.67, 812, 400 × 48, `expanded` | 196.67, 875, 276 × 48, `inline` |
| Content safe area bottom | 139 | 83 |

- Minimized, both circles stay inside the centred 400 pt group: the tab circle
  at its leading edge, the prominent circle at its trailing edge. The
  accessory fills the space between them with 14 pt gaps.
- Trigger: the placement became `inline` 70 pt into the first downward drag
  (offset −82 to −12), with the finger still down.
- Scrolling back did not restore the bar: a slow 458 pt drag back up (offset
  586 to 128, not reaching the top) left it minimized and `inline`. Tapping
  the minimized tab circle restored it.
- Scrolling back to the top restored it
  (`duo-phone-open-portrait/minimize-hand-top-light`): minimized at offset 0
  on the way down, still `inline` at offset −56 on the way back, and
  `expanded` with the safe area back at 139 in the frame the offset reached
  the resting −82, while the scroll was still decelerating.

## iPhone Duo, physical, open in landscape

`duo-phone-open-landscape/<case>`, the same phone and scenes, 951 × 669 pt
window. Content safe area at rest: top 82, bottom 34, leading 0, trailing 84.

Open in landscape the tab bar is the vertical rail again, in the trailing
84 pt inset, with the folded posture's sizes: capsule 48 wide at x 879, tab
buttons 44 × 58 at a 50 pt pitch, no labels.

| Element | 4 tabs | 4 + prominent | 4 + search in rail | 3 + prominent + search | 4 + prominent + search |
| --- | --- | --- | --- | --- | --- |
| Rail capsule | 879, 433, 48 × 212 | 879, 373, 48 × 212 | 879, 383, 48 × 262 | 879, 373, 48 × 212 | 879, 323, 48 × 262 |
| Circle | none | 879, 597, 48 × 48 | hidden, 900, 597, opacity 0 | 879, 597, 48 × 48 | 879, 597, 48 × 48 |

- The circle is 48 × 48 under the rail with a 12 pt gap, and the rail moves up
  60, as when folded. The rail's bottom without a circle is 645, 24 pt above
  the bottom edge.
- Search with `.tabViewSearchActivation(.searchTabSelection)`, selected from
  code: the circle is selected and the pill goes to opacity 0, but no keyboard
  and no bottom field appear. The search field stays in the navigation bar row
  (627, 26, 240 × 44), ending 84 pt from the trailing edge. Tapping the circle
  does open the bottom field; see
  [native bars layout](native_bars_layout.md#search-field-and-close-button).
- Bottom accessory with a prominent tab: 50, 597, 775 × 48 in the content
  column at the circle's row, `expanded`. Content safe area bottom 72.
- Minimize by hand (`duo-phone-open-landscape/minimize-hand-light`): two
  downward drags of about 440 pt each left the rail, the circle and the
  accessory unchanged and `expanded`.

### Differences between devices

| Behaviour | iPhone 17 Pro, iOS 27.0 (sim) | Duo folded, iOS 27.1 (sim) and 27.2.1 (phone) | Duo open, portrait (phone) | Duo open, landscape (phone) |
| --- | --- | --- | --- | --- |
| Bar | horizontal, 21 pt side margins (360 wide) | vertical rail in the right inset | horizontal, 400 wide, centred | vertical rail in the trailing inset |
| Circle size | 62 × 62, bar height | 48 × 48, rail width | 62 × 62 | 48 × 48 |
| Circle position | trailing, 8 pt after the housing | below the rail, 12 pt gap | trailing, 8 pt after the housing | below the rail, 12 pt gap |
| Room for the circle | housing 360 → 290 wide | rail unchanged, moves up 60 | housing 400 → 330 wide | rail unchanged, moves up 60 |
| Six tabs (4 + search + prominent) | "More" item, no circle | five rail items + circle | five bar items + circle | five rail items + circle |
| Plain search field | below the title, full width | zero height | navigation bar row, 240 wide | navigation bar row, 240 wide |
| Minimize | collapses to a 48 pt tab circle, 28 pt from the edge | none (simulator) | collapses to a 48 pt tab circle at the group's leading edge | none (by hand) |
| Accessory | above the bar, `inline` when minimized | content column, always `expanded` | above the bar at the group's width, `inline` between the circles when minimized | content column, always `expanded` |
| Search activation selected | bottom field with 8 pt margins, bar hidden | bottom field ending in the rail column, rail stays | bottom field and close button centred, bar hidden | tapped: bottom field centred, rail stays; from code: field stays in the navigation bar |

## Minimized circle positions (rule used by Liquid Prism)

Rule: minimized, the tab circle and the trailing circle sit on the bar
group's centre line at the group's ends. When the group spans its row, the
window less the bar's 21 pt side margins, they are inset by
(bar height − 48) / 2 = 7 pt; when the group is narrower than its row, they
are flush with its ends.

| Capture | Window | Group (x) | Spans row? | Rule | Native |
| --- | --- | --- | --- | --- | --- |
| iPhone, minimize (4 tabs, + prominent, + search) | 402 | 21 to 381 (row 21 to 381) | yes | 28 and 326 | 28 and 326 |
| iPhone, search activation, collapsed tab | 402 | 21 to 381 | yes | 28 | 28 |
| iPhone, plain search tab, hidden reserved circle at rest | 402 | 21 to 381 | yes | 326 | 326 |
| Open Duo, minimize by hand (+ prominent + accessory) | 669 | 134.67 to 534.67 (row 21 to 648) | no | 134.67 and 486.67 | 134.67 and 486.67 |
| Open Duo, accessory inline (from the circles, 14 pt gaps) | 669 | same | no | 196.67, 276 wide | 196.67, 276 wide |
| Apple Music, open Duo, minimized (plain search tab) | 669 | about 134 to 535 | no | circles at the group's ends | at the group's ends (pixels) |
| Open Duo, search activation, collapsed tab | 669 | same | no | 134.67 | **21** |
| Open Duo, plain search tab, hidden reserved circle at rest | 669 | same | no | 486.67 when minimized | 600 (opacity 0, at rest) |

- The rule reproduces every minimized frame captured on both devices and the
  iPhone's search-active tab circle.
- It does not reproduce the open Duo's search-active tab circle: there native
  lays the collapsed tab out at x 21 with a hidden trailing circle at x 600,
  in the window less 21 pt margins and without the 7 pt inset, while the
  field and close button rise as a centred group. That circle is under the
  keyboard (top 624). Liquid Prism keeps it at the group's leading end
  (134.5 in a 669 pt window). Matching it would need the bar's layout box to
  span the whole row while search is open, because a circle drawn outside
  the bar's box cannot be hit-tested; that is not built.
- The hidden reserved circle at x 600 is not the minimized position: Apple
  Music's minimized search circle sits at the group's trailing edge.

## Apple Music on the open Duo (portrait)

`apple-music-open-portrait/`: screenshots of Apple's Music app on the same
phone (iOS 27.2.1), about one every 2.4 s, while the owner scrolled the Home
tab by hand with a song playing. Another app's views cannot be read, so these
are observations from pixels, not frames. The folder holds the owner's
library and some notification banners; it stays on this Mac.

- At the top of Home the bar is expanded: Home, New, Radio, Library and
  Search are five items in one housing, with the mini player above the bar at
  the bar group's width. Search is an ordinary bar item with its label, not a
  separate circle.
- After a downward scroll the bar is minimized: a Home circle at the group's
  leading edge, the mini player inline, and a Search circle at the group's
  trailing edge. This matches the probe's plain search tab, which leaves the
  bar for the trailing circle when minimized.
- Scrolled back part of the way, with the "Recently Played" header near the
  top of the screen, the bar is still minimized.
- Scrolled back to the very top, with the large "Home" title showing, the bar
  is expanded again. The probe does the same by hand.
- The group's position and width match the probe: about 134 to 535 pt across.

## Checked against Apple's documentation

- Search tab: Apple's `TabRole.prominent` page says a `.search` tab "may
  receive the prominent visual treatment by default" when no tab is
  `.prominent`. On iOS 27.0 to 27.2.1 the captures show it only with
  `.tabViewSearchActivation(.searchTabSelection)`; a plain search tab stays in
  the bar. iOS 26 separated it by default, so apps built for iOS 26 look
  different from this probe.
- Minimize restore: the `TabBarMinimizeBehavior` overview says the example
  "minimizes the tab bar as soon as someone scrolls down through a feed, and
  restores it when they scroll back up". Observed by hand on the phone, in
  the probe and in Apple Music: the bar restores only when the scroll back
  reaches the top edge, not on a partial scroll back.
- `automatic`: documented as "On iOS, iPadOS, tvOS, and watchOS, the tab bar
  does not minimize", which matches.
- Accessory: documented as above the bar at normal size and inline when the
  bar is collapsed "on iPhone", which matches the iPhone and explains the
  rail postures staying `expanded`.
- Minimize is documented as "supported for tab bars on only iPhone".

## Not measured

- The open Duo's close-button dismissal and transition timing (they need a finger; XCUITest does not run
  on the phone). The probe's own bundle id could not be installed ("This
  device has reached the maximum number of installed apps using a free
  developer profile"), so it ran as `dev.rehmatsg.liquidPrismExample`.
- On the phone: anything needing a finger (minimize, close-button dismissal,
  tap timing), and frame-by-frame transition timing.
- iPad top tab bar with roles (skipped for time).
- Reduce Motion behaviour.
- Rendered colours of the glass bodies (circle, minimized tab, accessory); only
  glyph colours were sampled.
- The visual collapse and expansion of the housing during minimize and restore
  are not frame changes in the view tree; their durations come from a
  variable-frame-rate screen recording and are approximate.
- Spring parameters behind the transitions; only sampled frames.
- Dark appearance for the search and minimize-only scenes (dark was captured
  for the rest scenes and for accessory + prominent + minimize).
- Duo minimize with `onScrollUp`; Duo dark appearance beyond the resting rail.
