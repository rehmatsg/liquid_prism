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

## Not measured, to settle when built

Edit-mode animation timing, the drag visuals, and Reset were not captured.
Section collapse and expand timing is now measured (one critically damped
spring, 0.25 s response, driving rows, the rows below and the chevron; see the
spec), and a selected tab inside a collapsed section leaves no row selected. `customizationBehavior(.disabled, for:)` pinned a tab into the top
bar in the capture, which was unexpected and is not modelled.
