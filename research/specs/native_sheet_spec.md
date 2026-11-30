# Native sheet navigation titles and chrome

Reference: SwiftUI `.sheet` containing a `NavigationStack` with `.navigationTitle`, a `.cancellationAction` and a `.confirmationAction` item, on the iPhone Duo simulator, iOS 27.1 (24A94232), default Dynamic Type. Captured by `testSheetAudit` in `research/probes/native_stretch_merge_probe/` (modes `sheet-audit+<options>`), which presents the sheet, records UIKit frames at rest and after a 225 pt upward scroll, and saves a screenshot of each.

## Coverage

| Posture | Window | Status |
| --- | --- | --- |
| iPhone Duo, folded | 466 × 678, compact width | Captured |
| iPhone Duo, unfolded | 951 × 669 | Not captured: the simulator has no command-line fold control |
| Regular iPhone | 402 × 874 | Not captured: only the iOS 27.1 runtime is installed, and it accepts the Duo device type alone |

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
