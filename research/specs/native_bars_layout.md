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
