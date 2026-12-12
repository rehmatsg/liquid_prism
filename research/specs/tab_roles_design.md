# Design: tab roles, tab bar minimize, bottom accessory and search tab

Design note for #189 (prominent tab) and #138 (minimize, bottom accessory,
search tab). The native behaviour it follows is measured in
[native_tab_roles_spec.md](native_tab_roles_spec.md) on an iPhone 17 Pro
simulator, a folded iPhone Duo (simulator and phone) and an open iPhone Duo in
portrait and landscape (phone). Numbers below are from that spec unless marked as a Prism
choice.

All four features are additive. A tab bar without roles, minimize or an
accessory lays out and behaves as it does today.

## Scope decisions

- The four features share one layout: a bar group made of the housing, an
  optional trailing circle and an optional accessory. They are designed
  together and built in the order below, each as one pull request.
- Prism has no "More" tab. Native shows one on the iPhone for six tabs; the
  Duo shows every tab plus the circle. Prism follows the Duo: every tab is
  laid out, and the existing compact pitch rules shrink them.
- Search activation (the bottom search field that replaces the bar) is the
  last phase. The plain search tab needs no new behaviour: by default native
  treats it as an ordinary tab.

## API

### Roles

```dart
enum PrismTabRole { prominent, search }

PrismTab(
  label: 'Add',
  icon: Icon(CupertinoIcons.add),
  role: PrismTabRole.prominent,
)
```

- `PrismTab.role` is nullable; null is an ordinary tab. It joins `==`,
  `hashCode` and `debugFillProperties`.
- At most one tab may have each role (assert).
- A prominent tab always takes the trailing circle. A search tab takes the
  circle only when search activation is on (phase 4) and no prominent tab
  exists, or while the bar is minimized. Otherwise it is an ordinary tab in
  the housing, with its label. This matches all three devices.
- The tab stays in `tabs` at its own index. `selectedIndex` and `onSelected`
  work as for any tab, so the app decides what selecting it does. Native
  selects a prominent tab like any other and shows its page.

### Minimize

```dart
enum PrismTabBarMinimizeBehavior { never, onScrollDown, onScrollUp }

PrismTabBar(
  minimized: true,
  onExpand: () {},
)

PrismScaffold(
  tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollDown,
)
```

- `PrismTabBar.minimized` is a controlled flag, so a bar outside a scaffold
  can be minimized by its owner. `onExpand` is called when the minimized tab
  is tapped.
- `PrismScaffold.tabBarMinimizeBehavior` drives that flag from the body's
  scroll. The default is `never`: native `automatic` did not minimize in the
  captured fixture, and existing apps must not change.
- A vertical bar (the folded Duo rail, or `axis: Axis.vertical`) ignores the
  flag. Native does nothing there.

### Bottom accessory

```dart
PrismScaffold(
  tabBarAccessory: MiniPlayer(),
)

enum PrismTabBarAccessoryPlacement { expanded, inline }
PrismTabBarAccessoryPlacement.of(context)
```

- `tabBarAccessory` is any widget. The scaffold draws the 48 pt glass capsule
  and gives the child its bounds; the child reads its placement from the
  inherited `PrismTabBarAccessoryPlacement` to switch layouts, as native
  content reads `tabViewBottomAccessoryPlacement`.
- It lives on the scaffold, not the bar, because it changes the body's bottom
  inset and, on the rail, sits in the content column.

### Search activation (phase 4)

```dart
PrismScaffold(
  tabBarSearch: PrismTabBarSearch(
    controller: controller,
    onSubmitted: ...,
  ),
)
```

- Present only with a `PrismTabRole.search` tab. It makes that tab the
  trailing circle, and selecting it replaces the bar with a `PrismSearchField`
  that rises with the keyboard. Closing it re-selects the previous tab through
  `onSelected`.
- The exact shape of `PrismTabBarSearch` is settled when the phase starts; it
  should reuse `PrismSearchField`'s controller, tokens and scopes.

## Layout

One rule covers the captured postures: the iPhone and the open Duo in
portrait use the horizontal bar, the folded Duo and the open Duo in landscape
use the rail. Sizes in points.

| | Horizontal bar | Vertical rail |
| --- | --- | --- |
| Circle size | bar height (62) | rail width (48) |
| Gap to housing | 8 | 12 |
| Room for the circle | housing shrinks by size + gap; tabs re-pitch | rail keeps its size and moves up by size + gap |
| Circle content | icon only; label hidden but kept for semantics | same |
| Minimized tab | 48 circle, selected icon only | not applicable |
| Minimized circle | 48, same centre | not applicable |
| Accessory, expanded | 48 high, 8 above the group, the group's full width | 48 high in the content column, in the circle's row |
| Accessory, inline | in the bar row, 14 after the minimized tab, 14 before the circle or 28 from the edge | not applicable |

- The group (housing, gap, circle) keeps the width the bar would have without
  a circle. On the iPhone that is the full width less 21 pt margins; on the
  open Duo it is 400, centred. Prism's existing sizing decides that width
  (`PrismTabBarSizing`), and the circle is carved out of it.
- Housing and circle are separate surfaces in the bar's `PrismGroup`, 8 pt
  apart, so they share a backdrop and merge like other grouped chrome.
- Minimized, both circles sit on the group's centre line, inside the group's
  bounds: the tab circle at its leading edge and the trailing circle at its
  trailing edge. This is measured on the open Duo's centred bar. On the iPhone
  the same circles sit 28 pt from the screen edges, 7 pt inside the resting
  group. Rule: the inset is (bar height − 48) / 2 when the group spans its
  row (the window less the bar's side margins), and 0 otherwise; see
  `native_tab_roles_spec.md`, "Minimized circle positions". The open Duo's
  search-active tab circle (x 21) is outside this rule.
- Body bottom inset: unchanged by minimize (83 on the iPhone both ways);
  plus 56 (48 + 8) while the accessory is expanded.

## Behaviour

Prominent tab:

- Selecting it does not move the selection pill. The pill fades out where it
  is in 0.23 s; the circle's glyph takes the tint and pops to 1.25x, back
  through 0.93x, settled after about 0.6 s. The circle's glass does not change
  colour.
- Selecting an ordinary tab afterwards fades the pill in at that tab, lifted,
  settling in about 0.38 s.
- The circle is not part of pill travel or the tab drag: a drag along the
  housing never reaches it.
- Semantics: one button named by the tab's label, with the selected state.

Minimize:

- Trigger: 65 pt of scroll in the configured direction within one drag.
  Shorter drags do not add up. It fires while the finger is down.
- Restore: tapping the minimized tab, scroll-to-top from the status bar, or
  scrolling back until the content reaches its top edge. A scroll back that
  stops short of the top does not restore it. Confirmed by hand on a phone in
  the probe and in Apple Music; the simulator's scripted drags missed the
  top-edge restore, so gesture behaviour in this area is verified by hand.
- Collapse: the housing contracts towards the selected tab while the other
  items fade, in about 0.12 s; the 48 pt circle grows from 46 to 48 in 0.25 s.
  Restore runs the other way. These two durations come from a screen recording
  and are approximate; treat them as starting values.
- The minimized tab shows the selected icon in the selected colour, in light
  and dark. Its semantics are the tab's label with the value "Collapsed".
- Tapping the minimized trailing circle selects that tab and restores the bar.
- Reduce Motion: switch states without the contraction (a Prism choice; not
  captured).

Accessory:

- The placement value and the body inset change in the frame minimize starts.
  The capsule moves on two springs of its own, started in the same frame as
  the bar's morph: minimizing, its span first and its row 0.03 s later;
  restoring, its row first and its span 0.05 s later
  (`native_tab_roles_motion_spec.md`, "Bottom accessory"). It is drawn under
  the bar.
- While tab-bar search is open it stays `expanded`, 8 pt above the bar row
  (bar) or above the circle's row (rail).
- Sidebar, top and side docks, or no tab bar: not shown by native on the
  captured devices. Prism places it at the bottom of the content column with
  the bar's margins, `expanded`.

## Pitfalls from #138, and how the design avoids them

- Icon colours never fall back to black in dark mode: the minimized tab and
  the circle resolve their colour through the same foreground path as bar
  items; a test covers both in dark appearance.
- The selected colour survives minimization: the minimized tab draws the
  selected copy of the icon, not the unselected copy tinted.
- The accessory does not reserve width for a hidden pill: inline width is
  computed from the circles actually shown.
- Layout and size agree during the transition: one progress value drives the
  housing width, the circle sizes and the accessory frame, and hit testing
  uses the same interpolated rects.

## Phases

1. Prominent tab (#189): `PrismTabRole.prominent`, the circle in horizontal
   and vertical bars, selection behaviour, semantics.
2. Minimize: `PrismTabBar.minimized`, `onExpand`, the scaffold behaviour and
   trigger, the search tab's move to the trailing circle while minimized.
3. Bottom accessory: `tabBarAccessory`, both placements, body insets.
4. Search activation: the search tab as the circle, the bottom field, the
   keyboard rise, restore of the previous tab.

Each phase adds its values to `PrismTabBarStyle` only where an app would
reasonably override them (circle gap, minimize distance), and records any
native value it has to re-measure in the spec.

## Open points

- The prominent circle's rendered glass colour and the transitions' spring
  parameters are not measured; phases 1 and 2 start from the sampled frames.
- Whether the iPad top tab bar shows roles differently is not captured and is
  out of scope until Prism has that bar.
- Search activation on the open iPhone Duo in landscape: a code-driven
  selection of the native search tab showed no bottom field and kept the field
  in the navigation bar. That was not a tap and is unverified; Prism uses the
  folded rail behaviour (field in the circle's row, close button in the rail's
  column) in every rail posture until a tap is captured.
- Search activation's resting row: native's bar-row field frames are only
  captured mid-transition on the iPhone and from code on the open Duo (field
  229, 875, 406 x 48, close hidden). Prism keeps the field 12 points after the
  collapsed tab with the close button in the minimized trailing circle's
  place, and always shows the close button.
