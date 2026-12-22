# Native music search probe

A SwiftUI copy of a music app's Search tab: a large title, a profile button, a
search field and a grid. It scrolls the page and opens search on a fixed
timeline and writes every frame's positions to `Documents/frames.jsonl`.

```sh
xcodegen generate
xcodebuild -scheme MusicSearchProbe -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' build
xcrun simctl launch <id> dev.prism.musicsearchprobe [inline] [drawer]
```

`drawer` pins the field with a navigation bar drawer; `inline` puts the large
title in the bar's row. The page is scrolled by setting its offset, not by
touch, so flings and snapping are not covered.

## Findings, iOS 27.0, iPhone 16 Pro simulator (402 × 874)

| State | Large title | Large title in the row |
| --- | --- | --- |
| Rest | title 119.7, field 168 | title 63.7, field 116 |
| Scrolled, pinned | small title 73.7, field 116 | small title 73.7, field 116 |
| Editing, from rest or pinned | field 62, no title or buttons | same |

- The field is 370 × 44, 16 points from the sides, and 315 wide while edited,
  beside the close button.
- Opening moves the field up into the bar's row and narrows it in one spring of
  about 0.35 s that passes its end by 0.8 points. The title and the bar's
  buttons fade in its first 0.1 s, and the page's content moves up with it.
- Closing is the same spring back. The title fades in over its last half.
- No standard setup drops the bar's row while scrolling: the field pins under a
  small title.
