# Native bar items across push and pop (iOS 27.0)

Measured on 2026-12-08 for issue 139 with
`research/probes/native_bar_transition_probe`.

## Capture

| Item | Value |
| --- | --- |
| Device | throwaway iPhone 17 Pro simulator (`iPhone18,1`), 402 × 874 pt at 3× |
| OS | iOS 27.0 (24A434) simulator runtime; Xcode 27.2, iOS 27.2 SDK |
| Appearance | light; dark repeated for `swap` and `bottomSwap` push and pop |
| Text size | default (large) |
| Title mode | `.navigationBarTitleDisplayMode(.inline)`; `--large` repeated for `swap` |
| Reduce Motion | off; on repeated for `swap` and `drop` |
| Sampling | `CADisplayLink`, every frame (60 Hz on the simulator) |

Method. One SwiftUI app. Each scene is a `NavigationStack(path:)` whose root
(page A) pushes page B with a `NavigationLink(value:)`. Pages are a
`ScrollView` of saturated stripes over a full-bleed gradient, so glass always
has colour behind it. Bar items are
`ToolbarItem(id:placement:) { Button(_:systemImage:) {} }` with `.topBarTrailing`,
`.topBarLeading` or `.bottomBar`; bottom bars use `ToolbarSpacer(.flexible,
placement: .bottomBar)` between items. Items that sit side by side without a
spacer share one glass capsule. Presentations use `.fullScreenCover` and
`.sheet` with their own `NavigationStack`.

An XCUITest drives each run: (a) tap Push; (b) tap the back button; (c) press
at x = 1, drag at 160 pt/s to 62 % of the width (x 249), hold 1.5 s, release;
(d) the same to 35 % (x 141); and a third swipe to exactly 50 % (x 201). On
every display frame the app writes each view's presentation frame in window
points and the product of the presentation opacities of the view and its
ancestors. A passive gesture recognizer on the window logs the finger. Times
below are seconds from the start of the page slide unless stated. "Capsule"
is the glass view of a bar item group (`UIPlatformGlassInteractionView`);
"glyph" is the symbol `UIImageView`. Sizes are presentation frames, so they
include scale transforms.

Raw data: `artifacts/native_bar_transition_probe/part1/samples*/` (JSON lines),
per-run summaries in `artifacts/native_bar_transition_probe/part1/analysis/`,
screen recordings `part1/<scene>.mp4`, frame strips in
`artifacts/native_bar_transition_probe/frames/` (`swap-push-30fps.png`,
`swap-held-swipe-3fps.png`, `swap-swipe-release-15fps.png`).

## Resting geometry used below

| Element | Frame (x, y, w × h) |
| --- | --- |
| Navigation bar | 0, 62, 402 × 54 |
| Inline title label "Page A" | 173.0, 73.7, 55.7 × 20.7 |
| Back button capsule | 16, 62, 44 × 44; chevron 29.7, 72.7, 16.3 × 23.0 |
| Leading xmark capsule | 16, 62, 44 × 44; xmark 26.3, 73.7, 22.7 × 21.3 |
| Trailing star + heart capsule | 278.7, 62, 107.3 × 44 |
| Trailing star + bell capsule | 280.3, 62, 105.7 × 44 |
| Lone trailing item | 342, 62, 44 × 44 |
| Bottom items (folder, compose) | 28, 798 and 326, 798, each 48 × 48 |

The trailing edge of a trailing capsule stays at x 386 whatever its width.

## Page slide

| Property | Push | Pop (tap) |
| --- | --- | --- |
| Top page card | 402 → 0 | 0 → 402 |
| Page underneath | 0 → −121 (30 % of the width, parallax) | −121 → 0 |
| Dimming over the page underneath | opacity 0 → 1 | 1 → 0 |
| Start after touch-up | 0.09–0.19 s (first visible frame; varies with build time) | 0.04–0.06 s |
| Card settles within 0.5 pt | 0.30–0.35 s after it starts | 0.30–0.35 s |
| Progress at 1, 2, 3, 6 frames | 0.32, 0.45, 0.56, 0.80 | 0.30, 0.44, 0.55, 0.79 |
| Fit | critically damped spring, response 0.295 s, initial velocity 8 progress/s, starting 0.036 s before the first moved frame (rms 0.001) | same curve |

The page cards (`_UIParallaxTransitionCardView`) have rounded corners while
they move (visible in the recordings). Push and pop follow the same curve.

## What each kind of item does on a tapped push or pop

Times are from the page card's first movement. "Materialize" means the
capsule fades in while shrinking to its resting size; "dematerialize" is the
reverse.

| Case (scene) | Capsule | Glyphs |
| --- | --- | --- |
| Same single item on both pages (`same`) | Stays: frame and opacity constant. | The glyph view is replaced in one frame by an identical one at the same frame. No visible change. |
| Same two-item group (`same2`) | Stays, no bulge. | Both glyphs replaced in one frame, identical frames. No visible change. |
| Group with one item changed (`swap`: star+heart → star+bell) | Same capsule view persists and bulges: 107.3 × 44 → peak 123.9 × 52.9 (w at +0.17 s, h at +0.13 s), undershoot to 102.9 × 43.0 at about +0.37 s, settles at 105.7 × 44 by +0.57 s. Trailing edge stays at x 386. | Kept glyph (star) is replaced in one frame, then scales with the capsule (28.3 × 27 → 33.1 × 32.5 → 28.3 × 27) and shifts with it. Removed glyph (heart) shrinks to 0.2 scale about its own centre and fades out (opacity below 0.01 by +0.27 s). Added glyph (bell) grows from 0.2 scale at its final centre and fades in (opacity 0.99 by +0.23 s). The two cross at about +0.12 s (heart 0.46, bell 0.54). Both start 0.02–0.03 s after the page card. |
| Group gains an item (`grow`: star → star+heart) | The 44 × 44 circle becomes the 107.3 × 44 capsule: same view, leading edge moves 342 → 278.7, peak 115.6 × 52.8 (h at +0.15 s, w at +0.23 s), settles by +0.50 s. | Star slides left with the capsule (x 349.7 → 289.7, peak 34.0 × 32.4). Heart grows from 0.2 scale at its final centre and fades in. |
| Group removed (`drop`) | Dematerializes in place: 107.3 × 44 → 123.3 × 52.8 about its centre while fading 1 → 0, done by +0.35 s (largest at +0.32 s). | Both glyphs scale with it (star 28.3 → 32.6 wide) and fade with it. |
| Group added (`add`) | Materializes in place: from 123.3 × 52.8 at opacity 0 to 107.3 × 44 at opacity 1, frame settled by +0.22 s. | Glyphs scale from 1.15 × 1.2 down with the capsule and fade in. |
| Back button appears (every push) | Materializes at 16, 62: 52.8 × 52.8 (1.2×) at opacity 0 → 44 × 44 at 1. Starts +0.02–0.05 s, frame settled +0.22–0.25 s. | Chevron 19.6 × 27.6 → 16.3 × 23.0 with the capsule. |
| Back button leaves (every pop) | A new capsule view at 16, 62 grows 44 → 52.7 while fading 1 → 0; settled (invisible) by +0.47 s. | Chevron grows with it and fades. |
| Leading item ↔ back button (`leading`, `leadingBoth`) | The leading capsule at 16, 62 persists and bulges 44 → 53.8 × 52.9 (peak +0.13–0.17 s), settles back to 44 × 44 by +0.58 s. | Xmark shrinks to 0.2 about its centre and fades; chevron grows from 0.2 and fades in, in the same capsule. Reverse on pop. A trailing item shared by both pages (`leadingBoth`) does not move. |
| Bottom item identical on both pages (`bottomSame`) | Stays: 48 × 48, no bulge. | Unlike the navigation bar, the glyph cross-fades in place: the old glyph shrinks to 0.7 scale (folder 30 × 24 → 21 × 16.8) and fades out by +0.33 s; a new one grows from 0.7 and fades in, settled by +0.68 s. |
| Bottom item changed (`bottomSwap`: folder → trash) | Same capsule bulges 48 → peak 58.7 × 57.8 (+0.12–0.15 s), back to 48 by +0.55 s. | Folder shrinks to 0.2 and fades; trash grows from 0.2 and fades in. The shared compose item cross-fades at 0.7 scale as in `bottomSame`. |
| Bottom bar removed (`bottomDrop`) | Each capsule dematerializes in place: 48 → 57.6 (1.2×) while fading, done by +0.35 s. Reverse on pop (materialize, frame settled +0.20 s). | Glyphs scale 1.2× with their capsule. |

Pops mirror pushes: the same element types, sizes and timings with the roles
of A and B swapped (summaries `part1/analysis/<scene>-pop.txt`).

In the recordings, glyphs that grow in or shrink out are blurred while small,
and the materializing back button is blurred while large (frame strip
`frames/swap-push-30fps.png`). The blur radius was not measured.

### Fitted springs (`analyze.py --fit`, `swap` push)

Normalized progress fits; response in seconds. They describe these runs only.

| Element and property | Response | Damping | Peak overshoot |
| --- | --- | --- | --- |
| Back button capsule size (52.8 → 44) | 0.375 | 0.78 | 2.4 % |
| Back button capsule opacity (0 → 1) | 0.340 | 0.84 | none |
| Outgoing glyph size (1 → 0.2) | 0.415–0.425 | 0.74 | 3 % |
| Outgoing glyph opacity (1 → 0) | 0.375 | 0.78 | 2.5 % (opacity reaches −0.02) |
| Incoming glyph size (0.2 → 1) | 0.275–0.290 | 0.68–0.70 | 6–7 % |
| Incoming glyph opacity (0 → 1) | 0.340 | 0.84 | none |
| Page card, title label | see Page slide | | |

Opacity is spring-driven: removed elements overshoot to about −0.02 before
settling at 0 (recorded presentation opacity).

### Fits used by Prism's flight

Refitted with `research/probes/native_bar_transition_probe/fit_flight.py`
from the raw samples (`part1/samples/*.jsonl`, `part1/samples-reducemotion/`)
by least squares over every frame from the card's first movement, dropping
frames where the presentation layer stalled or glitched (one repeated frame
early in `swap`, `grow` and `swap`-pop runs; single outliers at about +0.23 s
in `swap` and +0.27 s in `leading`). Times are seconds from the card's first
movement. Springs are `response / damping`, unit step from rest.

| Property | Model | rms |
| --- | --- | --- |
| Capsule frame between two pages (`grow` centre) | spring 0.375 / 0.78 from +0.044 (free fit 0.378 / 0.782) | 0.010 |
| Capsule height bulge, `h × (1 + 0.2 b(t))` (`swap`, `leading`) | `b = 1.407 (S(t) − S(t − 0.091))`, S = spring 0.362 / 0.561 from +0.020 | 0.021 |
| Capsule width bulge, `w + min(0.2 w, 16) b(t)` (`leading`; checked on `swap`, `grow`, `bottomSwap`) | `b = 1.298 (S(t) − S(t − 0.116))`, S = spring 0.383 / 0.513 from +0.013 | 0.038 (median error 0.1 to 0.4 pt) |
| Incoming glyph size (0.2 → 1) | spring 0.28 / 0.69 from +0.034 | 0.021 |
| Incoming glyph opacity | spring 0.34 / 0.84 from +0.029 | 0.010 |
| Outgoing glyph size (1 → 0.2) | spring 0.42 / 0.74 from +0.034 | 0.011 |
| Outgoing glyph opacity | spring 0.375 / 0.78 from +0.025 | 0.010 |
| Materializing capsule size and opacity (back button, `add`, `bottomDrop` pop) | size spring 0.375 / 0.78 from +0.006; opacity 0.34 / 0.84 from +0.011 | 0.043 (runs differ by up to two frames at the start) |
| Dematerializing capsule size and opacity (`drop`, `bottomDrop`, back button on pop) | spring 0.375 / 0.78 from 0 | 0.017 |
| Reduce Motion fade in / out (`swap`, `drop`) | spring 0.34 / 0.84 from +0.023; spring 0.375 / 0.78 from +0.012 | 0.025 / 0.027 |
| Identical bottom glyph, out (1 → 0.7 scale, 1 → 0 opacity) (`bottomSame` push and pop, compose in `bottomSwap`) | size spring 0.354 / 0.798, opacity spring 0.348 / 0.811, both from 0 | 0.020 / 0.020 |
| Identical bottom glyph, in (0.7 → 1 scale, 0 → 1 opacity) | size spring 0.348 / 0.819, opacity spring 0.318 / 0.877, both from 0 | 0.021 / 0.020 |
| Reduce Motion capsule frame (`grow` push and pop, captured 2026-12-09) | spring 0.375 / 0.78 from +0.026 (push) and +0.024 (pop), used from +0.025; free fit 0.376 / 0.789 | 0.013 |

The navigation bar's glyph springs fit the bottom cross-fade poorly (incoming
size rms 0.050), so it has its own springs. The bottom bar's capsule bulge
(`bottomSwap`) starts about one frame earlier than the navigation bar's and
otherwise follows the same fit within 0.06 of the 48 pt circle.

The bulge is the same shape on both axes: a spring toward the swollen size,
held about 0.1 s, then a spring back, which gives the measured peak at +0.13
to +0.17 s and the undershoot near +0.37 s. The kept glyph scales with the
bulged capsule; swapped glyphs keep their own size and only move with it.
Under Reduce Motion a capsule's frame moves on the same frame spring, without
the bulge: `grow` captured with Reduce Motion on (`reduceMotion: true` in the
sample header; `artifacts/native_bar_transition_probe/part1-reducemotion-grow/`,
throwaway iPhone 17 Pro simulator, iOS 27.0) widens 44 → 108.9 → 107.3 over
+0.03 to +0.43 s at constant height, its star sliding with it at fixed size.

## Title

| Phase | Outgoing title | Incoming title |
| --- | --- | --- |
| Push | Moves with the page underneath: x 173.0 → 52.4 (−120.6, the 30 % parallax), opacity 1. It is clipped by the incoming card's leading edge, so it disappears under the card. | Rides on the incoming card: its container (`ViewControllerMatchingView`) moves 402 → 0 with the card, so the title slides in from the right edge, fully opaque. |
| Pop (tap) | Rides on the outgoing card: 173.3 → 575.1 (+401.8). | Moves with the page underneath from the parallax offset to 173.0. |
| Interactive swipe | Page B's title x = 173.3 + card x at every frame (exact). | Page A's title is shown through a portal whose container is at x = −0.3 × (402 − card x) and whose width ends at the card's leading edge. |

No title opacity change was recorded in any run; the effect is clipping and
movement. With `--large`, the inline title labels stay at opacity 0 and bar
items behave exactly as with inline titles (same peaks and timings within one
frame); the large title's own motion was not analysed.

## Interactive back swipe

Bar items do not follow the finger. Capsules and glyphs of page B keep their
frames and opacity for the whole drag and hold; only the page card, the page
underneath, the dimming view and the titles move. The item morph to page A
runs after release, as on a tapped pop. On cancel, page B's items are rebuilt
(new views) at identical frames: no visible change.

Exception: when a capsule persists with a different width (`grow` popping from
star+heart to star), its width tracks the drag. With the card at progress p
(card x / 402), the capsule had covered about 0.5 p of its width change (p
0.10 → 0.041, 0.31 → 0.145, 0.52 → 0.252, 0.58 → 0.289) and the star about
0.25 p of its travel. The removed heart stayed fully opaque and full size
during the drag and shrank out only after release. In `swap` (width change 1.6
pt) the bell moved 1 pt during the drag.

| Property | Measured |
| --- | --- |
| Card start | the card began moving once the finger had travelled about 16 pt |
| Card vs finger while held | card x = finger x − 15.6 (x 249.3 → 233.7; 201 → 187.3; 140.7 → 126.3) |
| Card vs finger while moving | lags the finger by about 20 pt at 160 pt/s (one frame of motion plus the 15.6 pt offset) |
| Dimming opacity | 1 − card x / 402 (0.419 at card 233.7) |
| Page underneath | x = −0.3 × (402 − card x) |
| Release at 58 % (card 233.7) | completed in all 11 scenes |
| Release at 47 % (card 187.3 to 189.7, zero finger velocity) | completed in 9 of 11 scenes, cancelled in `bottomDrop` and `leadingBoth` |
| Release at 31 % (card 126.3) | cancelled in all 11 scenes |
| Card motion after release | damped spring, response 0.295–0.315 s, damping 0.84–0.86, starting 0.01–0.05 s after touch-up, fitted initial velocity 0–6 progress/s (rms ≤ 0.002 in all 33 runs) |
| Completion time after release | 0.43 s from 233.7 to 402; 0.44 s from 187.3 to 402; 0.42 s from 126.3 back to 0 |
| Item morph after a completed swipe | the back chevron starts fading at touch-up; capsule morphs start 0.06–0.08 s after it, with the same sizes as a tapped pop (shared capsule peak 125.1 × 53.0 in `swap`) |

Frame strips: `frames/swap-held-swipe-3fps.png` (hold, items fixed, titles
clipped by the card) and `frames/swap-swipe-release-15fps.png`.

### By hand on a phone

Captured on 2026-12-09 for issue 301 by the owner's finger, on a physical
iPhone Duo held open in portrait (669 × 951 pt, iOS 27.2.1, classic bar
layout), with the probe's `swap` scene (`--scene swap`, run name `manual`).
Per-frame samples, in the format `analyze.py` reads:
`artifacts/native_bar_transition_probe/phone-hand/swap-open-portrait/swap-manual.jsonl`.

- Two long holds: the page card at about x 300 for about 5 s (finger at 355
  to 371), and at about x 190 for about 3 s (finger at 214 to 225). For the
  whole drag and both holds page B's bar items kept their frames and opacity:
  back capsule 20, 48 × 48 at opacity 1; trailing capsule x 418.7, 106.3 × 48
  at opacity 1; glyphs `chevron.backward`, `star` (x 429.7, 28.3 wide) and
  `bell` (x 488, 26 wide) at opacity 1.
- The only change during the drag was the trailing capsule's width,
  106.3 → 106.7 (and x 418.7 → 418.3) as the card passed x 223 (p 0.333);
  page A's capsule is 107.3 wide. On the phone's 1/3 pt grid that step means
  the capsule had covered about half of the width change at that progress,
  and the second hold (p up to about 0.28) stayed below the next step. Both
  agree with the simulator's 0.48 p below.
- Both long swipes completed after release (the path count went to 0 at
  touch-up; released at finger x 371 and 225 with forward motion). A short
  quick swipe (finger 7 → 86 in 0.4 s) cancelled with no change to the bar.
- The glyph swap and the back button's dematerialize ran only after touch-up.
  In the second completed swipe the new capsule and glyph views appear 0.04 s
  after touch-up and every morph (trailing capsule, back capsule, chevron fade,
  bell, heart) starts 0.086 s after touch-up, together. The scripted runs had
  the chevron fading from touch-up and the capsules 0.06 to 0.08 s later.

Apple Music on the same phone, held swipes from Playlists back to Library,
seen in screenshots taken about every 2 s
(`artifacts/native_bar_transition_probe/phone-hand/apple-notes-open-portrait/`;
the folder says notes, the app is Music), not per-frame samples: at rest
Playlists has a back button, a "+, list" capsule and a separate "…" circle
8 pt apart, and Library has one two-item capsule. During the held swipe the
back button and every Playlists glyph stay at full opacity and in place,
while the "…" circle shifts toward the "+, list" capsule and the two glass
shapes merge into one connected shape with a neck, further the further the
page is dragged. After release the shapes become Library's single capsule
and the glyphs swap.

So the scripted result holds by hand: glyphs, labels and materialization
wait for the release, and only the geometry of glass that persists tracks
the gesture, part of the way, including neighbours merging.

Fits from the `grow` swipe runs (`fit_flight.py`, 85 samples): the persisting
capsule's width follows 0.480 p (rms 0.0055), and its kept glyph travels
0.253 p of its distance (rms 0.0029), which is the capsule centre's share:
every glyph of the outgoing page rides with its capsule's centre at its own
size, the leaving heart included.

## Presented cover and sheet

| Scene | Observation |
| --- | --- |
| `.fullScreenCover` | The cover slides up from y 874 over page A in its own container above the navigation controller. Page A's capsules keep their frames and opacity (107.3 × 44 trailing, 48 × 48 bottom) and are covered by the cover's opaque page; nothing in page A's bars moves, fades or bulges during presentation. |
| `.sheet` | Same: the sheet (812 pt tall, top at y 62 at rest) slides over page A's bars, which do not change. Page A dims behind the sheet. |

On dismissing the cover, page A's trailing capsule swelled to 116.3 × 47.7 for
about 0.8 s, starting 0.05 s after the touch-down on the cover's close button,
which sat at the same screen point as page A's heart item. The sheet run
(close button at a different point) showed no swell. The cause was not
isolated.

## Reduce Motion

With Reduce Motion on (`ReduceMotionEnabled` in `com.apple.Accessibility`;
`UIAccessibility.isReduceMotionEnabled` read true in the app):

- The page slide, parallax and dimming are unchanged (card settles 0.30–0.35 s
  after it starts).
- Bar items do not scale or bulge. Removed and added glyphs and capsules only
  cross-fade at fixed size (outgoing gone by +0.35 s, incoming opaque by
  +0.25 s).
- A persisting capsule whose width changes keeps its height and springs to the
  new width and position (`grow` 44 → 107.3: spring 0.375 / 0.78, about 2 %
  overshoot, settled by +0.43 s); its kept glyph moves with it at fixed size.
  An earlier reading of `swap` (107.3 → 105.7) as a jump within two frames
  came from the 0.5 pt change threshold of `analyze.py`; the samples show the
  same smooth change.

## Appearance

Dark appearance gave the same frames, peaks and timings as light for `swap`
and `bottomSwap` push and pop (within one frame). Only colours differ.

## Behaviour summary for a reimplementation

- Items live in one bar layer above the pages; they never slide with a page.
- An item group that exists on both pages is the same capsule. If its content
  is identical nothing visible happens; if content or width changes, the
  capsule bulges (about +16 pt wide and 1.2× tall at the peak, 0.13–0.17 s
  after the slide starts) and settles with a small undershoot by about 0.57 s.
- Inside a persisting capsule, glyphs that leave shrink to 0.2 scale about
  their centre and fade; glyphs that arrive grow from 0.2 scale at their final
  centre and fade in. The cross-over is about 0.1 s after the slide starts.
- A capsule with no counterpart materializes (from 1.2× height and +16 pt
  width, or 1.2× for a circle, at opacity 0) or dematerializes (the reverse)
  in place.
- The back button is a capsule like any other: it materializes on push and
  dematerializes on pop, and it takes over a leading item's capsule when one
  exists.
- Bottom bars follow the same rules except that an identical bottom item
  still cross-fades its glyph at 0.7 scale.
- During an interactive swipe only the geometry of a persisting capsule
  tracks the finger (0.48 of the gesture progress, confirmed by hand on a
  phone), its glyphs riding with its centre; glyph fades and materialization
  wait for the release.
- Titles never fade; they move with their page (incoming on the card,
  outgoing with the 30 % parallax) and are clipped by the card edge.
- Presented covers and sheets slide over the bars, which stay unchanged.

## Prominent items

Captured on an iPhone 17 Pro simulator, iOS 27.0 (24A434), with the probe's
`prom*` scenes and `--plain`, push and pop.

- A prominent (`.glassProminent`) and a regular item morph like two regular
  ones: one capsule, the usual bulge, and a cross-fade of the symbols, also when
  both show the same symbol.
- The tint fades on its own spring, not with the frame: response 0.335 to
  0.365 s, damping 0.84, in both directions, fitted to the red channel of the
  glass beside the symbol (rms 0.02 to 0.03). That is the incoming glyph's
  opacity spring (0.34 s, 0.84).
- Items with the same id keep their capsule. Otherwise the capsule in the same
  place turns into the new one, whatever its tint: in `promSwap` the prominent
  checkmark becomes the ellipsis, and the regular plus beside it shrinks into
  it.
- A leaving capsule merges into the one that stays and takes on its tint on the
  way: a prominent one pales, and a regular one turns blue.
- The symbol of a capsule that stays while its neighbour leaves blurs out and
  back in. Prism keeps it sharp.

## Not measured

- Glyph blur during the scale-in and scale-out (seen in recordings only).
- Bulge and morph values for text items, menus, and
  groups of three or more.
- Large-title motion itself (only the bar items were checked with `--large`).
- Interactive swipes with a non-zero release velocity (flicks); all swipes here
  were held still before release.
- A real device for tapped pushes and pops (the interactive swipe was
  recorded by hand on a phone, above), ProMotion rates, and iOS versions
  other than 27.0 and 27.2.1.
- Toolbar items under a `TabView`, and search fields in bars.
- Sheet and cover dismissal by gesture.
- Increase Contrast and Reduce Transparency.
