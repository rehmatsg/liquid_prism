# Native sidebar tab sections and customization (iOS 27.0)

Measured on 2026-12-08 for issue 190 with
`research/probes/native_bar_transition_probe` (scenes `sections`,
`sectionsCustom`, `sectionsHidden`, flag `--lockSongs`). Resting sidebar
material, width and row motion on the iPhone Duo are in
[native adaptive layout](native_adaptive_layout.md#sidebar) and are not
repeated here.

## Capture

| Item | Value |
| --- | --- |
| Regular width | throwaway iPad Air 11-inch (M4) simulator, iOS 27.0 (24A434), 820 × 1180 pt portrait, horizontal size class regular, safe area top 32, bottom 20 |
| Compact width | throwaway iPhone 17 Pro simulator, iOS 27.0, 402 × 874 pt, horizontal size class compact |
| Appearance | light; dark repeated for rest, sidebar and edit mode on the iPad |
| Text size | default |

Code (`TabSectionsScene.swift`):

```swift
TabView(selection: $selection) {
    Tab("Home", systemImage: "house", value: "home") { ... }.customizationID("tab.home")
    Tab("Search", systemImage: "magnifyingglass", value: "search", role: .search) { ... }.customizationID("tab.search")
    TabSection("Library") {
        Tab("Albums", systemImage: "square.stack", value: "albums") { ... }.customizationID("tab.albums")
        Tab("Songs", systemImage: "music.note", value: "songs") { ... }.customizationID("tab.songs")
        Tab("Artists", systemImage: "music.microphone", value: "artists") { ... }.customizationID("tab.artists")
    }.customizationID("section.library")
    TabSection("Playlists") {
        Tab("Favourites", systemImage: "heart", value: "favourites") { ... }.customizationID("tab.favourites")
        Tab("Recent", systemImage: "clock", value: "recent") { ... }.customizationID("tab.recent")
    }.customizationID("section.playlists")
    Tab("Settings", systemImage: "gear", value: "settings") { ... }.customizationID("tab.settings")
}
.tabViewStyle(.sidebarAdaptable)
.tabViewCustomization($customization)
```

Each tab is a `NavigationStack` with a large title over coloured rows.
`sections` omits `.tabViewCustomization`. `sectionsHidden` adds
`.defaultVisibility(.hidden, for: .sidebar, .tabBar)` to Recent. `--lockSongs`
adds `.customizationBehavior(.disabled, for: .sidebar, .tabBar)` to Songs.
The customization is kept in `@State`, saved to `UserDefaults` as JSON on
change and reloaded at launch.

Method: XCUITest taps and drags; after each step the test posts a Darwin
notification and the app dumps every visible view (frames in window points,
fonts, colours, symbol names); the test saves a screenshot and the
accessibility tree. Evidence:
`artifacts/native_bar_transition_probe/part2/` (screenshots `<scene>-<step>.png`,
dumps `samples*/snap-*.json`, customization JSON in `samples*/*.jsonl`
events) and montages in `artifacts/native_bar_transition_probe/frames/`
(`ipad-edit-flow.png`, `ipad-variants.png`, `phone-compact.png`,
`phone-more-and-locked-songs.png`).

## Regular width, sidebar hidden: top tab bar

The iPad launches with the sidebar hidden and a floating tab bar at the top.

| Element | Measured |
| --- | --- |
| Bar glass | 471.5 × 44 at x 174.25, y 32 (centred), corner radius 22 |
| Sidebar toggle | first item, 56 × 36 button at x 178.25, `sidebar.leading` symbol 24 × 18.5 |
| Tab items | cells 36 tall at y 36: Home 78.5, Library 87, Playlists 96.5, Settings 97 wide, contiguous from x 234.25 |
| Item label | 17 pt; selected SF Semibold in the accent colour (0, 0.533, 1) on a selection pill; others SF Medium, black (light) |
| Label inset in its cell | 15.5–16 pt each side |
| Search tab | pinned at the end, separate from the scrolling items: 48.5 × 36 at x 593.25, `magnifyingglass` 20.5 × 20 |
| Page buttons | `_UIFloatingTabBarPageButton` 26.5 × 36 at both ends, visible only when items overflow |

Sections in the top bar:

- Each `TabSection` becomes one text item with the section title ("Library",
  "Playlists"). The section's tabs do not appear in the bar.
- Order: Home, Library, Playlists, Settings, then Search pinned at the end.
  Declaration order is kept except that the search-role tab moves to the end.
- Tapping a section item selects it (semibold, accent, pill) and shows the
  section's first tab (Albums, with its own large title "Albums").
- Long-pressing a section item was not tested.

## Regular width, sidebar shown

Tapping the toggle shows the sidebar over the content (content dims and keeps
its layout; the top bar is hidden). Light-appearance values:

| Element | Measured |
| --- | --- |
| Sidebar | 280 wide, full height, from x 0 |
| Top buttons | with customization: "Edit" glass capsule 62.5 × 44 at x 10, y 32 (17 pt SF Medium, accent); always: toggle glass circle 44 × 44 at x 216 |
| Rows | 248 × 44 at x 16, contiguous; first row at y 95 |
| Row icon | accent tint, centred at x about 46 (for example `house` view 31 × 26.5 at x 30.5) |
| Row label | x 70, 17 pt SF Regular, label colour; selected row: SF Medium, white, white icon, on an accent capsule |
| Flat tabs | listed first, before any section, in declaration order, with Search second: Home, Search, Settings |
| Section header | its own 248 × 44 row; title at x 32 (16 pt inside the row), 17 pt SF Medium, secondary label colour (60, 60, 67, 0.6) light, (235, 235, 245, 0.6) dark |
| Header disclosure | chevron 14 × 10.5 at x 234.25, in a 44 × 44 accessory at x 219, same secondary colour; points down when expanded, right when collapsed |
| Header to first row | 0 (Library header 237–281, Albums from 281) |
| Gap before a header | 10 pt (last flat row ends at 227, Library header starts at 237; Artists ends at 413, Playlists header starts at 423) |
| Section rows | same geometry as flat rows, no extra indent |

Collapse: tapping a section header collapses it; its rows disappear, the
chevron points right and the next header moves up (Playlists header row from y
423 to y 291, keeping the 10 pt gap below the collapsed Library header, in the
`sidebar-2` dump). The whole header row is the target: the tests tap its title
at x 60.

### Collapse and expand motion

Measured on 2026-12-08 with `testCollapse` (scene `sections`, flag `--rows`,
which also samples the sidebar list's rows and each view's rotation): three
collapse and three expand taps on the Library header, every display frame
(60 Hz in the simulator), plus a screen recording (`sections-video.mp4`).
Evidence: `artifacts/native_bar_transition_probe/sections-collapse/`.

| Element | Motion |
| --- | --- |
| Section rows | move as one block with everything below them, 132 pt (3 × 44) up on collapse and down on expand; they stay opaque and are clipped at the header's bottom edge, so they slide in and out from under the header (recording) |
| Rows and headers below the section | move by the same distance on the same curve |
| Chevron | rotates between 90° (down, expanded) and 0° (right, collapsed) on the same curve as the rows |
| Opacity | no fade on any element |
| Start | the first frame after the touch-up |

Fit (`start + (end − start) · s(t − onset)`, unit spring, least squares over
the 0.6 s after the touch-up) for the Playlists header's y and the chevron's
angle, which agree on every tap:

| Tap | Response | Damping ratio | RMS |
| --- | --- | --- | --- |
| Collapse 1 | 0.260 s | 0.98 | 0.21% |
| Expand 1 | 0.250 s | 1.00 | 0.16% |
| Collapse 2 | 0.250 s | 1.00 | 0.21% |
| Expand 2 | 0.250 s | 1.00 | 0.04% |
| Collapse 3 | 0.245 s | 1.00 | 0.25% |
| Expand 3 | 0.250 s | 1.00 | 0.22% |

Collapse and expand share one critically damped spring with a 0.25 s
response that drives the rows, the content below and the chevron together.
The rows reach rest 0.37 s after the tap. The taps were scripted (XCUITest);
the curve after a tap is reliable, and a person tapping was not compared.

Selected tab inside a collapsed section (`testCollapseSelected`): with Songs
selected, collapsing Library hides the Songs row and nothing else in the
sidebar shows a selection: the Library header keeps its plain appearance and
no other row is highlighted. The Songs page stays on screen. Selecting Home
then and expanding Library again shows Home selected and Songs plain.

Without `.tabViewCustomization` (`sections`) the sidebar has no Edit button;
headers still collapse; the top bar is identical.

## Edit mode (regular width)

Entered with the sidebar's Edit button. The top bar comes back while editing.

| Element | Measured |
| --- | --- |
| Done | 44 × 44 glass circle at x 10, y 86, white `checkmark` on the accent colour |
| Reset | glass capsule 76.5 × 44 at x 183.5, y 86, "Reset" 17 pt SF Medium accent |
| Helper text | "Drag to customize items in the sidebar or tab bar.", 13 pt SF Regular, secondary label colour, in a 248 × 56 cell at y 149, text at x 32 |
| Visibility control | `checkmark.circle.fill` 26 × 26 at x 33 on every tab row, accent; an empty circle when unchecked |
| Row content shift | icon moves to x about 67 (centre about 82), label to x 106 |
| Reorder handle | `line.horizontal.3` 27 × 15 at x 220.5 (27 × 44 control), accent; only on rows inside sections, not on flat tabs |
| Row backgrounds | every tab row draws a capsule background while editing (screenshot) |
| Top bar | scaled to 1.05 (46.2 tall, labels 21.5 tall); the toggle disappears; each item is drawn as a separate chip 37.8 tall; the Search item is dimmed (tint alpha 0.298) |

What the user can do, as observed in `testEditFlow`:

| Action | Result |
| --- | --- |
| Tap a row (Recent) | Its circle empties. No change to the bar (Recent was not in it). |
| Tap Home | Its circle empties and Home leaves the top bar at once (bar: Library, Playlists, Settings, Search). |
| Drag Artists' handle above Albums | Order within Library becomes Artists, Albums, Songs. |
| Long-press Songs and drag it onto the top bar at Library's leading edge | Songs becomes its own bar item, before Library. |
| Tap Done | Unchecked tabs leave the sidebar (Home and Recent hidden); the top bar shows Songs, Library, Playlists, Settings, Search. The selection stayed on the hidden Home tab and its page stayed on screen. |
| Relaunch with the stored value | The same sidebar and bar (Songs, Library, Playlists, Settings, Search); Home is still the selected page. |

### Edit mode motion

Measured on 2026-12-09 with `testEditMotion` (scene `sectionsCustom`, flag
`--rows`, plus a screen recording `sectionsCustom.mp4`; evidence in
`artifacts/native_bar_transition_probe/sections-edit/`). Three Edit or Done
taps were usable; the first Edit tap had a 0.2 s main-thread hitch with no
display frames, so its onset is unknown and the second entry is used for
timing. Fits are least squares on known end points over the 0.6 s after the
touch-up.

| Element | Motion | Fit |
| --- | --- | --- |
| Edit capsule, sidebar toggle → Done circle, Reset capsule | swap in one frame, at full opacity, with no glass morph (per-frame samples and the recording) | none |
| Rows and section headers | move down 110 pt on entry (54 for the Done and Reset row under the returning top bar, 56 for the hint cell), up on exit | entry response 0.235 s, ratio 1.0, onset 35 ms after the touch-up (RMS 0.9%); exit 0.22 s, ratio 1.0, onset 45 ms (RMS 1.3%) |
| Hint cell ("Drag to customize items…", 13 pt) | fades in and out on the same curve as the rows | entry 0.23 s, ratio 1.0 (RMS 1.3%); exit 0.225 s, ratio 1.0 (RMS 2.0%) |
| Row icon and label | move 36 pt right on entry, back on exit | entry 0.255 s, ratio 0.88, onset 70 ms (RMS 0.9%); exit 0.24 s, ratio 0.9, onset 80 ms (RMS 0.9%) |
| Visibility circles | slide in 44 pt from the leading side and fade from 0 to 1; x progress and opacity are equal on every frame and match the row content | same as row content |
| Reorder handles | slide in 44 pt from the trailing side and fade, on the row content's progress | same as row content |
| Row capsules | every tab row draws a capsule in quaternary system fill (116, 116, 128, 0.08 in light); the selected row keeps its accent capsule | appearance not timed |

So the row content, circles and handles share one spring (about 0.25 s,
ratio 0.88 to 0.9) that starts about 35 ms after the spring that moves the
rows and fades the hint (0.22 to 0.235 s, critically damped).

Other observations from the same run:

- Tapping a row toggles its circle; the binding is not written.
- Reset (in edit mode) restores the declared order and shows every tab at
  once, without leaving edit mode; the binding is not written. Done after
  Reset, back at the default value, wrote nothing either, because the value
  did not change.
- While a handle was dragged, the source row stayed in place at 50% opacity;
  the lifted copy is drawn by the system drag session outside the sampled
  views, so the drag visuals remain unmeasured.
- The empty circle of a hidden tab is the `circle` symbol in the accent
  colour. The hint is 13 pt SF Regular in the secondary label colour, at
  x 32, 11 pt below the top of its 248 × 56 cell, wrapping in a 188.5 pt
  column.

### What `TabViewCustomization` stores

The binding was written once, 0.05 s after the Done tap, not during editing.
A fresh value encodes as:

```json
{ "identifier": "B4446B1B-2B9A-4694-AB1C-E06AEA860ECE", "perSectionState": [], "perTabState": [] }
```

After the edits above (`JSONEncoder`, `.sortedKeys`):

```json
{
  "identifier": "B4446B1B-2B9A-4694-AB1C-E06AEA860ECE",
  "perSectionState": [
    { "base": { "explicit": { "_0": "section.library" } } },
    { "childrenIDs": [
        { "base": { "explicit": { "_0": "tab.artists" } } },
        { "base": { "explicit": { "_0": "tab.albums" } } },
        { "base": { "explicit": { "_0": "tab.songs" } } } ] }
  ],
  "perTabState": [
    { "base": { "explicit": { "_0": "tab.songs" } } },
    { "tabBarVisibility": { "visible": {} }, "visibility": { "automatic": {} } },
    { "base": { "explicit": { "_0": "tab.recent" } } },
    { "tabBarVisibility": { "automatic": {} }, "visibility": { "hidden": {} } },
    { "base": { "explicit": { "_0": "tab.home" } } },
    { "tabBarVisibility": { "hidden": {} }, "visibility": { "hidden": {} } }
  ]
}
```

- The value is keyed by `customizationID`. Dictionaries encode as flat arrays
  of alternating key and value.
- Per section: the order of its children, only for the reordered section.
- Per tab: `visibility` (sidebar: `automatic` or `hidden`) and
  `tabBarVisibility` (`automatic`, `visible` or `hidden`), only for tabs the
  user changed. Unchecking Home set both to `hidden`; dragging Songs to the
  bar set `tabBarVisibility` to `visible`.
- The position of a tab in the top bar is not in the JSON; after relaunch the
  promoted Songs item was first. Whether that position comes from the drop
  point was not tested.
- The `identifier` is a UUID that stayed the same across edits and relaunch.

### Hiding the selected tab

Measured on 2026-12-09 with `testHideSelected` (scene `sectionsCustom`, flag
`--rows`; evidence in `artifacts/native_bar_transition_probe/sections-edit/`).
Home is selected when edit mode starts; its row keeps the accent capsule while
editing, and the other rows draw grey capsules.

| Step | Result |
| --- | --- |
| Uncheck Home (selected) | Its circle empties and its row loses the accent capsule: in the screenshot 2 s later it is a grey capsule like the others. No view in the row changed frame or opacity across the tap (per-frame samples), so the highlight is not faded by opacity; whether its colour cross-fades was not measured. In the top bar the Home item fades out over 0.43 s while the other items slide left, and no item shows a selection. |
| Done | The sidebar lists Search and Settings first with no row selected; the Home page stays on screen. |
| Select Settings | Settings is selected as usual. |

Outside edit mode the selected tab cannot be hidden, so how a resting bar's
selection pill leaves when its tab is hidden was not observed.

## Variants (regular width)

| Variant | Observed |
| --- | --- |
| `defaultVisibility(.hidden, for: .sidebar, .tabBar)` on Recent | Recent is absent from the sidebar at rest; in edit mode it is listed with an empty circle. |
| `customizationBehavior(.disabled, for: .sidebar, .tabBar)` on Songs | At rest Songs appears in the top bar as its own item, before Home, and the bar overflows (page button ">" shown, Settings scrolled out). In edit mode its sidebar row has no visibility circle (it keeps a reorder handle) and its bar chip is dimmed. |
| No `.tabViewCustomization` | No Edit button. |
| Dark appearance | Same geometry; header and chevron (235, 235, 245, 0.6); row labels white. |

## Compact width (iPhone, same code)

| Element | Measured |
| --- | --- |
| Tab bar | bottom floating bar, housing 360 × 62 at (21, 791) |
| Buttons | five `_UITabButton`s 77 × 54, 68.75 pt pitch, from x 25 |
| Items | Home, Albums, Songs, Artists, More |
| Labels | 10 pt; selected SF Semibold accent, others SF Medium black |

- Sections flatten: their tabs appear as ordinary tabs in declaration order,
  with no headers or grouping.
- With more than five tabs, the fifth slot is "More" (`ellipsis`). Its page is a
  plain list titled "More": Artists, Favourites, Recent, Settings, each with a
  disclosure chevron. Artists appeared both in the bar and in the list.
- The search-role tab appeared neither in the bar nor in the More list.
- The More page showed no Edit button.

## Not measured

- Sidebar show and hide timing on the iPad.
- Drag visuals: lifted row appearance, how the other rows make room and the
  drop, insertion indicators, drop targets in the bar.
- Drags from the bar back into the sidebar, reordering items within the bar,
  and dragging a tab between sections.
- How rows of hidden tabs appear when edit mode starts and leave after Done.
- Landscape iPad, Split View widths, and an iPad with the sidebar shown by
  default.
- Section header actions (`sectionActions`) and badges in the sidebar.
- The material of the iPad sidebar (measured only on the iPhone Duo; see
  [native adaptive layout](native_adaptive_layout.md#sidebar)).
- What a long press on a section item in the top bar does.
- Why Artists appears in both the compact bar and the More list, and where
  the search tab goes in compact width.
