# Native sheet navigation titles and chrome

Reference: SwiftUI `.sheet` containing a `NavigationStack` with `.navigationTitle`, a `.cancellationAction` and a `.confirmationAction` item, on the iPhone Duo simulator, iOS 27.1 (24A94232), default Dynamic Type. Captured by `testSheetAudit` in `research/probes/native_stretch_merge_probe/` (modes `sheet-audit+<options>`), which presents the sheet, records UIKit frames at rest and after a 225 pt upward scroll, and saves a screenshot of each.

## Coverage

| Posture | Window | Status |
| --- | --- | --- |
| iPhone Duo, folded | 466 × 678, compact width | Captured |
| iPhone Duo, unfolded | 951 × 669, landscape | Captured (frames from the probe, screenshots with `simctl io screenshot --display=3`) |
| Regular iPhone | 402 × 874 | Not captured: only the iOS 27.1 runtime is installed, and it accepts the Duo device type alone. Assumed below |

## iPhone Duo, folded

### Sheet frame

| Detent | Sheet frame | Safe area inside the sheet |
| --- | --- | --- |
| `.large` | (8, 8, 450 × 670) | bottom 34, right 76 |
| `.medium` | (8, 280, 450 × 390) | bottom 26, right 76 |

The sheet floats 8 pt inside every screen edge. The right safe area still reserves the sensor rail (84 pt of window inset minus the 8 pt sheet inset), and the close, back and confirm buttons stack vertically in that rail exactly as they do on a page. A scroll inside a `.medium` sheet first expands it to `.large`.

### Navigation row and title

The navigation bar is (8, 24, 450 × 58) for a `.large` sheet and (8, 296, 450 × 58) for a `.medium` one: 16 pt below the sheet's top edge and 58 pt tall, the same row as a page on the folded Duo.

| Configuration | Title | Subtitle | Title frame (`.large` sheet) |
| --- | --- | --- | --- |
| Automatic, root | 28 pt bold | | (24, 31, 140.3 × 34) |
| `.large`, root | 28 pt bold | | (24, 31, 140.3 × 34) |
| `.inlineLarge`, root | 28 pt bold | | (24, 31, 140.3 × 34) |
| Automatic, root, with subtitle | 22 pt bold | 11 pt medium | (24, 28, 110 × 26.7) |
| `.inline`, root | 17 pt semibold | | (24, 37.7, 85.3 × 20.7) |
| `.inline`, root, with subtitle | 15 pt semibold | 12 pt regular | (24, 31.7, 77 × 18.3) |
| Automatic, pushed | 17 pt semibold | | (24, 37.7, 85.3 × 20.7) |
| Automatic, `.medium` detent | 28 pt bold | | (24, 303, 140.3 × 34) |

- Every title is leading aligned 16 pt from the sheet's left edge, with or without toolbar items.
- The sizes equal the page values in `navigation_bar_spec.json` (`iphoneDuo.rail`): a sheet does not get a smaller or a larger title than a page.
- There is no separate expanded large-title row in any mode.

### Scroll behaviour

After the scroll the bar has moved up by its full 58 pt (row top 24 to −34) and the title alpha is 0 in every mode except the subtitle case, which was still mid-transition (row top 14, alpha 0.83). The bar hides with the content, as the page rail does.

## iPhone Duo, unfolded

### Sheet frame

| Detent | Sheet frame | Safe area inside the sheet |
| --- | --- | --- |
| `.large` | (149, 8, 653 × 661) | bottom 34, right 0 |
| `.medium` | (149, 276, 653 × 385) | bottom 26, right 0 |

The sheet is a centred 653 pt form sheet, 8 pt below the top edge and flush with the bottom. It does not reach the sensor rail, so it has no right safe area and no rail: the close button sits in the bar's leading corner at (169, 28, 40 × 40), the confirm button in the trailing corner at (742, 28, 40 × 40), and a pushed page adds a 48 × 48 back button at (165, 24) with close beside it at x 229.

### Navigation row and title

The control row is (149, 24, 653 × 58). Modes with an expanded title add a 52 pt row below it (bar height 110, or 129.3 with a subtitle).

| Configuration | Title at rest | Title frame | After scrolling |
| --- | --- | --- | --- |
| Automatic, root | 34 pt bold, expanded row, leading | (165, 85.7, 169.3 × 40.7) | 17 pt semibold, centred in the row |
| `.large`, root | 34 pt bold, expanded row, leading | (165, 85.7, 169.3 × 40.7) | 17 pt semibold, centred |
| Automatic, pushed | 34 pt bold, expanded row, leading | (165, 85.7, 169.3 × 40.7) | 17 pt semibold, centred |
| Automatic, `.medium` detent | 34 pt bold, expanded row, leading | (165, 353.7, 169.3 × 40.7) | sheet expands to `.large` first |
| Automatic, root, with subtitle | 34 pt bold over 11 pt medium | (165, 88.5, 169.3 × 40.7), subtitle at y 126.8 | 15 pt semibold over 12 pt regular, centred |
| `.inlineLarge`, root | 34 pt bold in the control row, leading; both buttons trailing at x 682 and 742 | (165, 27.7, 169.3 × 40.7) | 17 pt semibold, centred |
| `.inline`, root | 17 pt semibold, centred on the sheet | (432.7, 37.7, 85.3 × 20.7) | unchanged |
| `.inline`, root, with subtitle | 15 pt semibold over 12 pt regular, centred | (437, 31.7, 77 × 18.3) | unchanged |

- The control row stays pinned while scrolling; only the expanded row collapses.
- These are the horizontal-bar page values (`iphoneDuo.horizontal`: large 34, compact 17), so here too a sheet uses the page's title rules.

## Regular iPhone (assumed, not measured)

There is no rail on a regular iPhone, so a sheet is assumed to follow the same horizontal-bar page rules the unfolded Duo sheet follows: a 34 pt expanded title that collapses to a centred 17 pt title, a centred 17 pt title for `.inline`, and close and confirm buttons in the bar's corners. Liquid Prism already applies its page rules there, so nothing changes for regular iPhones until this is measured.

## Liquid Prism rule

`PrismScaffold(sheet: true)` takes its bar and title rules from the sheet's own shape. On a window with a sensor rail, a sheet narrower than the window minus one rail width on each side is clear of the rail: it uses the horizontal bar, the 34 pt expanded title and no rail insets. Any wider sheet overlaps the rail and keeps the rail layout with the 28 pt in-row title. The showcase's `ShowcaseSheetRoute.fitted` shapes the sheet like the native one: inset 8 pt when folded, a centred 653 pt form sheet when unfolded.

| Posture | Native | Liquid Prism |
| --- | --- | --- |
| Folded | Sheet inset 8 pt on every edge; 28 pt title in the row; buttons in the rail | Same layout through `ShowcaseSheetRoute.fitted`, but the automatic title is 17 pt semibold by owner preference; `inlineLarge` or `large` restores 28 pt |
| Unfolded | Centred 653 pt form sheet without a rail; 34 pt expanded title; close and confirm in the bar corners | Same layout, captured with `research/benchmarks/sheet_title_main.dart` |
