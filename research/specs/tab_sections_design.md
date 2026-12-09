# Design: sidebar tab sections and tab customization

Design note for #190. Native behaviour is measured in
[native_tab_sections_spec.md](native_tab_sections_spec.md) (iPad Air 11-inch
and iPhone 17 Pro simulators, iOS 27.0).

## Scope decisions

- Sections are built first and stand alone. They are layout only and need no
  state from the app.
- Customization (hide, reorder, promote to the bar) is a second, larger
  feature. Native stores it as a value the app persists and writes it once,
  when editing ends. Prism does the same with a controller.
- Prism has no iPad top tab bar. Where native collapses a section to one bar
  item there, Prism's bar keeps showing the section's tabs as ordinary tabs,
  which is also what native does at compact width.
- Prism has no "More" tab (see the tab roles design). At compact width every
  tab is laid out.

## API

### Sections

```dart
PrismTabBar(
  tabs: [home, settings, artists, albums, songs],
  sections: [
    PrismTabSection(title: 'Library', start: 2, count: 3),
  ],
  ...
)
```

- `tabs` stays one flat list, so `selectedIndex`, `onSelected` and every
  existing bar are unchanged. `PrismTabSection` names a contiguous run of that
  list by `start` and `count`, with a `title`. Sections must not overlap and
  must lie inside `tabs` (asserts).
- Only the sidebar placement draws sections. Horizontal bars and the rail
  ignore them and draw the flat list, as native does at compact width.
- In the sidebar, tabs outside any section are listed first, then each
  section, as native reorders them. The selection index still refers to
  `tabs`.
- A section header is a 44 pt row in the secondary label colour with a
  disclosure chevron; tapping it collapses the section. Collapsed state lives
  in the sidebar's state and is not persisted (a Prism choice; native keeps it
  in the view too).

### Customization

```dart
final customization = PrismTabCustomizationController();

PrismTabBar(
  tabs: [PrismTab(id: 'home', ...), ...],
  customization: customization,
)

customization.value;      // PrismTabCustomization: what the app persists
customization.addListener(save);
```

- Tabs that take part need a stable `PrismTab.id` (the counterpart of
  `customizationID`). Tabs without one cannot be hidden or moved.
- `PrismTabCustomization` is an immutable value with `==`, `hashCode` and
  `toJson`/`fromJson`: per tab, hidden or not; per section, the order of its
  children. That is what native's value held after a hide and a reorder.
- The controller changes once, when the person finishes editing, matching
  native.
- With a controller the sidebar shows an Edit button. Edit mode shows a
  visibility checkmark on every row and a reorder handle on rows inside
  sections, with Done and Reset.
- Hidden tabs leave the sidebar and the bar. If the selected tab is hidden,
  Prism keeps `selectedIndex` as it is and the app decides what to do; native
  also left the hidden tab's page on screen.

## Layout (sidebar)

From the spec, in points: sidebar 280 wide; rows 248 × 44 at x 16; label at
x 70 in 17 pt; section header a row of its own with the title at x 32 in 17 pt
medium, secondary label colour; chevron 14 × 10.5 near the row's trailing end;
10 pt gap before a header and none after it; section rows have no extra
indent. Edit mode: checkmark circle 26 × 26 at x 33, the row's icon and label
shift right by about 36, handle 27 × 15 at x 220.5.

## Phases

1. Sections: `PrismTabSection`, headers, collapse, semantics (header as a
   button with expanded or collapsed state).
2. Customization value and controller: `PrismTab.id`, `PrismTabCustomization`,
   applying hidden tabs and section order in the sidebar and the bar.
3. Edit mode: Edit, Done and Reset, the visibility checkmarks, and reordering
   by handle inside a section.

Dragging a tab between the sidebar and the bar is left out: Prism's bar has no
drop target and the native result was not fully characterised (the promoted
tab's position is not in the stored value).

## Applying a customization (as built)

- Order: the bar draws `tabs` in order, except that each section's tabs follow
  the stored order for that section's `id`. Stored ids that match no tab of
  the section are ignored, tabs the stored order does not name follow it in
  their declared order, and tabs without an `id` keep their slot. The sidebar
  uses the same order inside each section and lists loose tabs first.
- Hiding: a tab whose `id` is in `hiddenTabs` is left out of the bar and the
  sidebar. Tabs without an `id` are never hidden. The bar keeps at least two
  tabs: if a value would leave fewer, the first hidden tabs in drawn order stay.
  A section whose tabs are all hidden loses its header in the sidebar.
- Indices: `selectedIndex`, `onSelected` and `onLongPressed` always refer to
  `tabs`. The bar is drawn from the visible tabs in drawn order and maps each
  drawn slot back to its index in `tabs`, so taps, long presses, drags and
  keyboard activation report the app's own indices. Keyboard focus and the
  semantics order follow the drawn order.
- Hidden selection: when the selected tab is hidden, `selectedIndex` is left
  alone (native kept the hidden tab's page on screen). The bar then draws no
  pill and no tab in the selected colour, and its tabs report no selected
  state; the sidebar draws no selected row. The bar removes the pill at once,
  on the frame the value changes, because the visible tab count changes and the
  bar settles without motion; natively, unchecking the selected row in edit
  mode removed its highlight without an opacity fade, while the resting bar's
  pill leaving was not observed (see the spec). Selecting any tab brings the
  selection back with the bar's usual pill fade.
- Scaffold: `PrismScaffold` listens to the controller and lays out and routes
  search with the customized bar, so the rail length and the search tab's
  index count only drawn tabs; the sidebar receives the full bar.
- JSON: `{"version": 1, "hiddenTabs": [...], "sectionOrder": {id: [...]}}`
  with sorted ids and keys. `fromJson` reads newer versions as far as it
  understands them and skips entries of the wrong type.

## Edit mode (as built)

- With a controller the sidebar's top row has an Edit capsule at x 10, the
  height of the sidebar toggle (48 on the iPhone Duo; 44 on the iPad, where
  the toggle is 44 too). Edit swaps in one frame for a Done circle (confirm
  role, checkmark) at the same place and the toggle for a Reset capsule
  ending where the toggle ended, as natively. Native moves that row 54 pt
  down because its top tab bar returns while editing; Prism has no top bar,
  so Done and Reset stay in the top row.
- A 56 pt hint row opens above the first tab, with the rows below it, on
  `NativeMotion.sidebarEditLayoutIn` and `sidebarEditLayoutOut`. Row content
  shifts 36 pt and the visibility circles and handles slide 44 pt and fade on
  `sidebarEditAccessoriesIn` and `sidebarEditAccessoriesOut`, started 35 ms
  later. One progress drives each group.
- Every row draws a quaternary-fill capsule while editing; the selected row
  keeps Prism's selection fill (the measured Duo sidebar uses a grey
  selection capsule, not the iPad's accent capsule). An unchecked selected
  row loses its selection fill at once.
- Rows of tabs hidden in the stored value open and close with the hint row's
  progress when editing starts and after Done. Native timing for this is not
  measured.
- Tabs without an `id` get no circle and no handle; rows in a section without
  an `id` get no handle. Tapping a row toggles its circle; selection does not
  change while editing.
- Reordering: a vertical drag on a handle moves the row with the finger and
  slides the rows it passes continuously with the finger; on release the row
  goes to the nearest slot and every row settles from where it is on
  `NativeMotion.sidebarSectionDisclosure`. Native drag visuals were not
  measured, so this spring is borrowed. Handles also offer Move up and Move
  down accessibility actions, and every move is announced.
- Done writes the draft to the controller once, only if it changed. Reset
  replaces the draft with the default and stays in edit mode.

## Not measured, to settle when built

Edit-mode timing and Reset are now captured (see the spec); the drag visuals
were not.
Section collapse and expand timing is now measured (one critically damped
spring, 0.25 s response, driving rows, the rows below and the chevron; see the
spec), and a selected tab inside a collapsed section leaves no row selected. `customizationBehavior(.disabled, for:)` pinned a tab into the top
bar in the capture, which was unexpected and is not modelled.
