# Native bars across iPhone sizes and iPhone Duo positions

Measured on 2026-12-22 with two SwiftUI probes. Frames are read from the UIKit
view hierarchy, in points and window coordinates `(x, y, width, height)`.

| Probe | What it covers | Devices |
| --- | --- | --- |
| `research/probes/native_search_role_probe` | the search tab: resting, activated, typed, keyboard down, closed | 15 iPhone models on iOS 27.0 simulators, portrait and landscape; the owner's iPhone Duo |
| `research/probes/native_bars_probe` | title bar, top and bottom toolbars, search, tab bar, alone and together, with item-count limits | iPhone 18 Pro on iOS 27.0 simulators; the owner's iPhone Duo in nine positions |

The buttons were pressed through UIKit (`sendActions`), which runs the same
path as a finger tap. Setting the selection from code does not: on the open Duo
in landscape it selects search without opening the bottom field.

## Search field and close button

`Tab(role: .search)` with `.searchable` on the `TabView` and
`.tabViewSearchActivation(.searchTabSelection)`. The two form one group; the
close button is at its trailing end (left in right-to-left), 48 pt with a
gap of 8 above the keyboard and 12 without one. On a landscape iPhone both
are 44 pt.

### Above the keyboard

The group sits 8 pt above the keyboard.

| Window | Group |
| --- | --- |
| iPhone, portrait (375 to 440 wide) | the window less 8 pt a side |
| Duo shut and upright (466), Split View (469) | the window less 24 pt a side |
| iPhone SE landscape (667), Duo open and upright (669), Duo shut and sideways (678) | centred, 82% of the window |
| other iPhones in landscape (812 to 956), Duo open and sideways (951) | centred, 68% of the window |

- Nothing between 469 and 667, or between 678 and 812, was measured. Liquid
  Prism switches at 600 and 700.
- Duo shut and sideways with the rail on the right: the camera area covers
  x 594 to 678 at the bottom, so the group stops there and stays centred:
  84 to 594.
- Duo half folded and sideways: the group fills the trailing half, from the
  fold's margin (495.5) to the rail (867). Fully flat it is centred.
- Duo half folded and upright: the keyboard fills the lower half, and the
  group sits 8 pt above it like anywhere else.

### Without the keyboard

| Position | Group |
| --- | --- |
| iPhone, portrait | 88 to 28 pt from the trailing edge, beside the collapsed tab |
| iPhone, landscape | the last 440 pt before the safe area, at least 38 pt from the edge |
| Duo open and upright | the last 440 pt of the window, less 34 at the edge: 229 to 635 |
| Duo shut and upright, Split View | the whole row: 24 on the rail's side, 28 on the other |
| Duo shut and sideways | the rail's side, up to 68% of the window: 24 to 461, or 217 to 594 beside the camera |
| Duo open and sideways, flat or bent | the trailing half, past the fold: 495.5 to 927; right to left 34 to 455.5 |

With a rail the row's bottom is 24 pt above the window's, even where the
camera area lifts the rail itself.

## Toolbar overflow

`ToolbarItemGroup`s of symbol buttons, one more item at a time. A bar keeps
what fits and folds the rest into one `…` button.

| Position | Top items before `…` | Kept beside it | Bottom items before `…` | Kept beside it |
| --- | --- | --- | --- | --- |
| iPhone 18 Pro, portrait | 6 | 5 | 6 | 5 |
| iPhone 18 Pro, landscape | 10 or more | | 8 or more | |
| Duo shut and upright | 9 | 8 | 8 or more | |
| Duo shut and sideways | 7 | 6 | 7 | 5 |
| Duo open and sideways | 10 or more | | 8 or more | |
| Duo open and upright | 8 | 7 | 8 or more | |

- Items fold from the end. One with `.visibilityPriority(.high)` stays, last
  before `…`.
- The top `…` takes the next place in the last group's capsule, as an item of
  `ToolbarOverflowMenu` does. The bottom toolbar's stands beside its group in
  a circle of its own, which costs the shut Duo one more item sideways.
- The title gives way first, down to 30 pt ("Title" is 35 wide), after
  moving to the leading edge. Counts depend on symbol widths: these numbered
  circles are 40 pt items, most symbols 38.
- A rail shares one `…` between its top and bottom items. With a back button,
  five tabs and three bottom items, the bottom items fold first, from the
  end, then the top ones; the tabs never fold. Open and sideways that leaves
  two top items beside `…`, shut and upright one, shut and sideways none.

## Short windows

A window of compact vertical size class: every iPhone in landscape (375 to 440
high) and the shut Duo held sideways (466). iPhone 18 Pro, 874 wide with 62 pt
safe areas at the sides, unless noted.

### Tab bar

| | Regular | Landscape iPhone | Shut Duo sideways |
| --- | --- | --- | --- |
| Bar thickness | 62 (rail 48) | 44 | 44 |
| Tab | 54 high, label under a 25 pt icon | 36 high, 12 pt label beside an 18 pt icon | 40 × 54, 46 apart, icon only |
| Distance from the window's edges | 21 | 38 at the sides, 20 at the bottom | 26 |
| Trailing circle | 62 (rail 48) | 44 | 44 |

- The side margin is measured from the window's edge, over the safe area; the
  iPhone SE, which has none, has it too.
- A landscape tab is as wide as its own content (83.67 to 93.33 for short
  labels), 4 pt apart. Four make a bar 375 wide. Liquid Prism gives every tab
  the widest one's width, so its pill keeps one size: about 393.
- With `tabViewBottomAccessory` the bar is 640 wide and centred, its tabs equal.

### Beside a circle, at any height

The bar keeps to the leading edge and the circle to the trailing one. In
portrait three or more tabs fill the room between; two hug (188) on every
iPhone width and on the open Duo. In landscape the bar always hugs.

### Title bar and toolbars

- The row is 44 high from y 24, and content starts at 78. Its buttons are 38 pt
  from the window's edges; the title centres on the window.
- A large title never shows, at rest or pulled down: the title stays in the row.
- The bottom toolbar ends 22 pt above the window's bottom, 28 in portrait.
- The shut Duo's rail buttons are 44 pt circles, 52 apart in a group, in the
  same column as its 48 pt ones upright.

## iPhone Duo title bar and bottom bars

- With a rail, open or shut, an inline title starts at the window's layout
  margin (20 pt, or 0 beside a rail on the left, so 84), whatever the actions.
  A large title is 28 pt in the same row, and content starts at the same
  height as under an inline title.
- Open and upright there is no rail: an inline title is centred on the window
  until actions leave it no room, and a large title has a row of its own.
- Open and upright the top items are 40 pt circles 16 pt apart in a 48 pt
  capsule, 4 pt inside it: one item every 56 pt, against 52 in a rail.
- The bottom toolbar ends 24 pt above the window's bottom there, and the tab
  bar with its circle is 400 wide.

## A tab bar and a bottom toolbar together

On an iPhone the toolbar is laid out in the tab bar's row and drawn behind its
glass, where it can barely be seen. Liquid Prism stacks it above the tab bar.
