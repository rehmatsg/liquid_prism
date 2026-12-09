# Native tab bar motion: minimize, restore, search activation, prominent tab

Measured on 2026-12-08 to retune the motion of the minimize, search
activation and prominent tab features. The resting geometry of these
features is in `native_tab_roles_spec.md` and is not repeated here. That
spec's timings came from view frames and a variable-frame-rate recording;
this one replaces them where they differ.

## Capture conditions

| | iPhone | iPhone Duo |
| --- | --- | --- |
| Device | iPhone 17 Pro simulator (throwaway) | iPhone Duo simulator, folded (throwaway) |
| OS | iOS 27.0 (24A434) | iOS 27.1 (24A94232) |
| Window | 402 × 874 pt, 3x | 466 × 678 pt, 3x, right safe area 84 |
| Display link | 60 Hz | 60 Hz |
| Appearance | light, Large text, Reduce Motion off unless noted | light |

Portrait only. Gestures come from XCUITest. Every number below comes from the
captures in `artifacts/native_tab_roles_probe/motion/` (git-ignored):

| Case | Scene | Test |
| --- | --- | --- |
| `iphone/min-tap-4tabs` | 4 tabs, `--min onScrollDown` | `testMotionMinimizeTap` |
| `iphone/min-slow-4tabs` | same, 60 pt/s drag | `testMotionMinimizeSlow` |
| `iphone/min-tap-prominent` | + `--prominent` | `testMotionMinimizeTap` |
| `iphone/min-tap-search` | + `--search` (plain search tab) | `testMotionMinimizeTap` |
| `iphone/min-tap-accessory` | + `--accessory` | `testMotionMinimizeTap` |
| `iphone/min-top-4tabs` | 4 tabs | `testMotionMinimizeTop` |
| `iphone/search-activation`, `iphone/search-activation-warm` | `--search --searchOnTabView --searchActivation` | `testMotionSearch` (2 and 4 rounds) |
| `iphone/prominent` | `--prominent` | `testMotionProminent` |
| `iphone/reduce-min-tap`, `iphone/reduce-search` | Reduce Motion on | as above |
| `duo-sim/search-activation`, `duo-sim/prominent` | rail | as above |
| `iphone/min-tap-accessory`, `iphone/min-tap-accessory-prominent` | `--accessory` (+ `--prominent`), `--min onScrollDown` | `testMotionMinimizeTap` |
| `iphone/min-slow-accessory-prominent` | same, 60 pt/s drag | `testMotionMinimizeSlow` |
| `iphone/reduce-min-tap-accessory-prominent` | Reduce Motion on, `--accessory --prominent --min onScrollDown` | `testMotionMinimizeTap` |
| `iphone/search-accessory`, `duo-sim/search-accessory` | `--accessory --search --searchOnTabView --searchActivation` | `testMotionSearch` (3 and 2 rounds) |

## Method

`research/probes/native_tab_roles_probe` gained a `--motion` launch argument.
It starts `Sources/MotionExtractor.m` before any UI exists (the view sampler
of the first probe is not started) and writes `Documents/motion.jsonl`, which
`run.sh` copies next to the screenshots. The extractor:

- Intercepts `-[CALayer addAnimation:forKey:]` and logs every animation: class,
  key path, duration, begin time, timing function control points, from/to
  values, and for `CASpringAnimation` the mass, stiffness, damping, initial
  velocity and the derived response and damping ratio. Each record has the
  layer, its delegate view class, the view chain and the call stack.
- Intercepts the spring constructors used by the earlier probes
  (`UIViewSpringAnimationBehavior` init and setters,
  `UISpringTimingParameters` initializers, `UIViewPropertyAnimator`,
  `+[UIView animateWithDuration:…]` and
  `+[UIView animateWithSpringDuration:bounce:…]`).
- Samples, on every `CADisplayLink` frame, the presentation state of every
  layer in the bottom chrome region and the rail (window rect, bounds,
  position, transform, opacity, corner radius, filter inputs including
  `gaussianBlur.inputRadius`, and every property of `CASDF*`, glass, backdrop
  and portal layers), the content scroll offset, and the animatable flex
  values (`scaleX`, `scaleY`, drift) of `_UIFlexInteraction`. Only changed
  layers are written, plus a `gone` list.
- Logs touches (`-[UIWindow sendEvent:]`), keyboard notifications with their
  `userInfo`, and SwiftUI state changes (selection, `isPresented`).

Read a capture with `motion.py` (`events`, `layers`, `track`, `markers`) and
fit springs with `uv run fit.py` (least squares on
`start + (end − start) · s(t − onset)`, with `s` the step response of a
spring of the given response and damping ratio and an optional initial
velocity). "Response" is `2π / √(k/m)`; Flutter's
`SpringDescription.withDurationAndBounce(duration: response, bounce: 1 − ratio)`
is the same spring.

### What drives the motion

None of the transitions below uses a `CASpringAnimation` or a
`UIViewSpringAnimationBehavior` that could be read as "the" spring. The tab
bar minimize, restore and search open and close run as AnimationKit morphs:
`UIKit.UIViewInProcessLayerAnimationCoordinator` creates a
`UIKit.MagicMorphView` with an `AnimationKit.MagicMorphLayer` and two
`AnimationKit.MagicMorphTransformLayer`s per shape (outgoing and incoming
content, each named `source = <view>`), plus a new `CASDFElementLayer` for the
glass, and updates them in-process every frame. Their spring parameters are
not exposed (AnimationKit is Swift; its symbols are stripped). The springs
below marked **fit** are least-squares fits to those per-frame samples; their
error is given in the field's units. `UIViewSpringAnimationBehavior` objects
created during the transitions (ratio 1 / response 0.5, 1 / 0.3, 0.85 / 0.4,
0.85 / 0.6, 1 / 0.1) are not the morph's curves: none of them fits the
samples.

### Timing caveats

- Samples are taken at `CACurrentMediaTime()` in the display link callback.
  The in-process morph is evaluated on the same main-thread frame; the onset
  of each fit is the first frame on which the morph layers exist.
- The `CASDFElementLayer` of the search field reports the previous frame's
  value of its source (`_UITabHostedSearchContainer`): it lags by one frame.
- The simulator's main thread stalls during search activation (150–550 ms)
  and during every search close (400–1170 ms), in every round, including the
  fourth warm one. The morphs are time-based, so samples after a stall still
  lie on the curve, but the close transition has almost no samples; see "Not
  measured".
- XCUITest swipes squeeze the housing (presentation scale 0.953 at the
  trigger); the minimize morph starts from that squeezed shape. The squeeze is
  a transform on the glass element and relaxes on the morph spring.

## Minimize and restore (iPhone)

### Shared morph spring

| Property | Minimize (fit) | Restore (fit) |
| --- | --- | --- |
| Glass bounds (width and height), content crossfade, blur, trailing circle size, press-scale carry | response **0.300 s**, ratio **0.800**, initial velocity **+6.9 to +7.5** per s (progress units); rms 0.05 pt (bounds width, `min-slow-4tabs`), 0.0002 (crossfade opacity) | response **0.300 s**, ratio **0.800**, initial velocity **+7.02 to +7.11** per s; rms 0.0071 pt (bounds width), 0.0001 (crossfade) |
| Glass centre (position) | response **0.306 s**, ratio **0.845**, initial velocity **+7.35** per s; rms 0.03 pt, max 0.14 pt (`min-slow-4tabs`); same in `min-tap-4tabs` (0.306 / 0.846) and `min-top-4tabs` (0.306 / 0.845) | the shared spring: 0.300 / 0.800, rms 0.0034 pt |

- Restore fits from four restores (tap, hold, top edge, status bar) agree to
  within 0.001 s and 0.001 in ratio; the velocity range is 7.02 to 7.11.
- With response 0.300 s and ratio 0.800 the shape passes its target by
  1.6 % of the travel at about 0.22 s: the 360 pt housing contracts to a
  42.9 pt wide circle before settling at 48 (`min-slow-4tabs`), and expands to
  364.7 pt before settling at 360. The crossfade opacities run to −0.016 and
  1.016 with it.
- With the shared spring, the minimize centre would be off by up to 3.0 pt;
  a separate fit removes the error, so the centre is listed separately. The
  centre's undershoot is 0.76 % of its travel.

### What the morph moves

All on the shared spring `p` (0 at the resting bar, 1 at the circle) unless
noted:

| Element | From | To | Notes |
| --- | --- | --- | --- |
| Glass shape (`CASDFElementLayer`) | housing `21, 791, 360 × 62` | circle `28, 798, 48 × 48` | bounds on `p`, centre on the centre spring |
| Outgoing content (bar items and pill), `MagicMorphTransformLayer` | opacity 1, blur radius 0, scale 1 | opacity 0, blur radius 4, scale 48 / 62 = 0.774 | centred on the shape; scale is shape height / own height; opacity `1 − p`, blur `4 · p` |
| Incoming content (circle platter) | opacity 0, blur 4, scale 62 / 48 = 1.292 | opacity 1, blur 0, scale 1 | opacity `p`, blur `4 · (1 − p)` |
| Selected icon (`UIImageView` pair) | slot icon `57.3, 801` | circle icon `35.3, 808`, 33.3 × 28 both ends | the pair crossfades: incoming over `p` ∈ [0, 0.65], outgoing over `p` ∈ [0.35, 1] (restore, `min-tap-4tabs`) |
| Prominent circle | `319, 791, 62 × 62` | `326, 798, 48 × 48` | size on `p` (fit 0.307 / 0.803 v 8.7, same as the housing in that capture); centre stays at 350, 822 |
| Plain search tab | its bar slot `300, 795, 77 × 54` | `326, 798, 48 × 48` | its own glass element leaves the housing and morphs into the circle on `p`; reverse on restore |

Blur radii are `CAFilter` `gaussianBlur` `inputRadius` values.

### Sequencing

- **Minimize**: fires during the drag, after about 65 pt of scrolling in one
  drag (first probe). The morph layers appear on the next frame and the morph
  starts there. Everything starts together; nothing is staggered. The bar
  group view (`_UIBottomTabBarGroupView`) changes from `0, 791, 402 × 83` to
  `0, 798, 402 × 76` in the same frame. The old housing stays in the
  hierarchy, hidden, until the morph layers are removed about 0.86 s later.
- **Restore by tap**: touch down starts the circle's flex press (below). On
  touch up the selection does not change; the restore morph starts on the
  first frame after touch up (13.119 s up, first morph frame 13.141 s).
- **Restore with the finger held** (0.8 s press): identical, from touch up.
- **Restore at the top edge**: a flick back (`testMotionMinimizeTop`)
  decelerated through the top edge; the morph started in the frame the offset
  reached the top (offset −117.0 against a resting −116), during deceleration.
  The status bar tap restores when its scroll starts, as in the first spec.
  Both use the shared restore spring (0.300 / 0.800, v 7.10 and 7.03).

### Press on the minimized circle (the tap that restores)

| Phase | Measured |
| --- | --- |
| Touch down | `_UIFlexInteraction` on `_UITabBarPlatterView`: scale target **1.3333** (1 + 16 / 48), reached on the flex tracking spring **0.262 s / 0.625** (fit 0.2618 / 0.6249, rms 0.0001); peak 1.360 at 0.17 s when held. A glow view (`_UIFlexInteractionLittleGlowView`, 72 → 288 pt) appears at touch down. |
| Touch up, restore | The glass shape of the morph starts at the press scale reached so far (1.062 after a 124 ms tap in `min-tap-4tabs`, 1.117 after a 201 ms tap in `min-tap-prominent`, 1.333 after a hold) and relaxes to 1 **on the morph spring** (fit 0.300 / 0.800, v 7.07, rms 0.00004 for the hold), together with the bounds. It does not bounce: the only undershoot is the morph's own (0.995). |
| Touch up, outgoing circle | The old circle's own content keeps the flex release spring (**0.400 s / 0.375**, fit rms 0.0005, from 64.5 pt) but fades out on a critically damped spring (fit 0.506 s / 0.993) under the blur, so its bounce is barely visible. |

### Reduce Motion (`iphone/reduce-min-tap`)

`UIAccessibilityIsReduceMotionEnabled` true. The morph still runs with the
same elements, on a faster, critically damped curve: minimize bounds fit
**0.152 s / 0.996** (rms 0.013 pt), restore **0.150 s / 1.000** (rms
0.004 pt); about 0.38 s to settle instead of 0.75 s.

With a bottom accessory and a prominent tab
(`iphone/reduce-min-tap-accessory-prominent`, captured 2026-12-09) the bar's
restore morph fits 0.155 s / 0.987 (rms 0.08 pt), as above, but the
accessory keeps its full springs: row 0.299 s / 0.721 and span
0.360 s / 0.720, the span starting 0.04 s after the row (rms 0.05 pt and
0.009 pt), with the same 3.8 % overshoot, and the same per-frame widths as
without Reduce Motion. The minimize samples match the ones without Reduce
Motion as well. So under Reduce Motion native shortens the bar's morph and
leaves the accessory's motion unchanged; nothing switches without travel.

## Bottom accessory (iPhone)

Captured on 2026-12-08 on a throwaway iPhone 17 Pro simulator (iOS 27.0)
and, for the rail, a throwaway iPhone Duo simulator (iOS 27.1, folded); the
earlier `min-tap-accessory` capture was not in the artifacts folder and was
re-taken. The accessory is `_UITabAccessoryContainer`; its glass is a
`CASDFElementLayer` in the same SDF view as the bar, which reports the same
frame on every sample.

### What drives it

The accessory is not part of the bar's morph: no `MagicMorph` layers are
created for it, and the bar's morph spring (0.300 / 0.800 with an initial
velocity) does not fit it. UIKit sets the container's frame every frame from
two springs of its own, one for its row (`y`, the vertical centre) and one
for its span (`x` and width, which share one curve: their progress is equal
on every sample). Both start from rest. Their values repeat exactly across
captures and rounds; a sample sometimes repeats the previous frame's value
(a missed update), and those duplicates are dropped before fitting.

| Transition | First | Second |
| --- | --- | --- |
| Restore (tap, 4 restores in 2 captures) | row: response **0.300 s**, ratio **0.720**, velocity 0, from the first frame of the bar's restore morph; rms 0.0017 pt (`min-tap-accessory-prominent`, 14.85 s) | span: response **0.360 s**, ratio **0.720**, velocity 0, starting **0.050 s** after the row; rms 0.0029 pt (x), 0.0057 pt (width) |
| Minimize (during the drag, 3 minimizes in 3 captures) | span, from the first frame of the morph; overshoot 3.8 % (width 222 → 216.72) | row, about **0.02 to 0.03 s** later: response 0.43 to 0.475 s, ratio 0.745 to 0.751; overshoot 2.5 % (1.59 pt below 798) |

- Restore, per frame from the morph's first frame (row progress):
  0.051, 0.172, 0.324, 0.480, 0.624, 0.746, 0.844, 0.918, 0.971, 1.006,
  1.026, 1.036, 1.038; span progress from its first moving frame 0.037,
  0.127, 0.246, 0.377, 0.505, 0.624, 0.727, 0.814, 0.884, 0.938, 0.978,
  1.006, 1.023, 1.034, 1.038. Both overshoot by 3.8 % of their travel
  (2.4 pt up, 2.6 pt left, width +2.9 pt).
- Minimize fits are rough: the scroll keeps the main thread busy and the
  samples arrive at irregular times (rms 0.63 pt for the row on the 60 pt/s
  drag, 1.0 pt on the fast swipe; 1.9 to 2.7 pt for the span). The span's
  3.8 % overshoot is the restore springs' ratio (0.72); with the row's fitted
  ratio the overshoot would be 2.9 %. Liquid Prism uses 0.300 / 0.720 for the
  span and 0.475 / 0.745, 0.03 s later, for the row (the 60 pt/s drag fit).
- The order flips between the directions: minimizing, the accessory narrows
  above the bar first and drops into the row as the housing clears it;
  restoring, it rises out of the row first and widens as the housing grows.
  It never meets the prominent circle (closest shapes about 8 pt apart). It
  does overlap the housing: minimizing by up to 8 pt for 2 to 3 frames while
  the housing's items are below 20 % opacity, and restoring by up to about
  40 pt for 7 frames while the housing's items fade in. Native draws both as
  one SDF union, so they merge there.
- `placement` and the safe area change at the trigger, before the first
  morph frame is drawn (the marks are SwiftUI updates logged during the
  stall that follows the trigger), as the first spec found.
- The drag's squeeze of the bar (`m` scale 0.95 at the trigger) also scales
  the accessory's glass in its window frame; its bounds are not changed by
  it.

### Search with an accessory

- Bottom bar (`iphone/search-accessory`, 3 rounds): the accessory stays
  `expanded` (no placement change is reported) and moves from
  `21, 735, 360 × 48` to `28, 742, 346 × 48`: 8 pt above the 48 pt bar row
  the collapsed tab circle and the field start from, inset 28 pt from the
  window edges like the minimized circles. It is under the keyboard
  (top 546). The safe area bottom is 132 (`874 − 742`) until the keyboard's
  328 takes over. Closing returns it to `21, 735, 360 × 48` and 139.
- Rail (`duo-sim/search-accessory`, folded, 2 rounds): it stays `expanded`
  and moves from `50, 606, 290 × 48` up to `50, 550, 290 × 48`, 8 pt above
  the circle's row the field starts in, keeping its width; safe area bottom
  128 (`678 − 550`) until the keyboard's 304.
- Both moves fall in the main-thread stall after the search tap and close, so
  they have no samples; only the end frames are measured.

## Search activation (iPhone, `.searchTabSelection`)

Warm rounds (`search-activation` round 2, `search-activation-warm` rounds 2 to
4); the first round of each launch stalls up to 1.1 s.

### Open

| Time after touch up | Event |
| --- | --- |
| 0 | Morph layers created: the housing collapses to the leading circle (`28, 798, 48`) and the search field container `_UITabHostedSearchContainer` appears in the bar row at `88, 798, 286 × 48`; the field's glass is a new morph element. Selection becomes 20 in the same frame (11 ms). |
| 0.14 s (round 2) | `isPresented` true; the main thread is stalled for most of the next 0.3 s. |
| 0.28 to 0.33 s (warm rounds) | Keyboard notification: `UIKeyboardAnimationDurationUserInfoKey` **0.3833 s**, `UIKeyboardAnimationCurveUserInfoKey` **7**, end frame `0, 546, 402 × 328`. |
| from the keyboard | The container rises with the keyboard and settles at `8, 490, 386 × 48`, 8 pt above it. |

- The container's top is `min(798, keyboard top − 8 − 48)`: it stays in the
  bar row until the keyboard top passes 854.
- Its left and right edges move from the bar-row geometry (`88 … 374`) to the
  risen geometry (`8 … 394`) by the **rise fraction**
  `(798 − top) / (798 − 490)`, exactly: 0.155, 0.407, 0.619 against widening
  fractions 0.155, 0.407, 0.619 (`search-activation`, 21.83 to 21.90 s). The
  widening has no spring of its own.
- The rise follows the keyboard. Fit to the container top (with the 798 clamp
  excluded): response **0.318 s**, ratio **0.977** (rms 0.25 pt, max
  0.72 pt), the same in `search-activation` and `search-activation-warm`.
- Field platter `8, 490, 330 × 48` and close platter `346, 490, 48 × 48`
  inside the container.

### Close

- The close button acts on touch down: the keyboard will-hide notification
  (0.3833 s, curve 7, end `0, 874`) is posted 141 to 187 ms after touch down,
  before touch up.
- The main thread stalls for 0.4 to 1.2 s right after, in every round, so the
  drop has no samples. The first samples after the stall show the bar already
  restored (housing `21, 791, 290 × 62`, circle `319, 791, 62 × 62`, restore
  morph layers present) and the field still at full opacity in the bar row at
  `88, 798, 219 × 48`, its trailing edge 12 pt before the returned circle. It
  is removed about 230 ms later without fading (opacity 1 until removal),
  1.3 s after touch down.

### Reduce Motion (`iphone/reduce-search`)

Same sequence; the field still rises with the keyboard. Not fitted further.

## Prominent tab (`--prominent`)

| Phase | iPhone (`iphone/prominent`) | Duo (`duo-sim/prominent`) |
| --- | --- | --- |
| Touch down on the circle | flex press on `_UITabBarItemPlatterView`: target 1 + 16 / 62 = **1.258**, tracking spring 0.262 / 0.625; the glyph button `_UITabButton` drops to opacity **0.2** until touch up | same |
| Touch up | flex release **0.400 s / 0.375** (fit 0.4000 / 0.3749, rms 0.0001) from the press value with its velocity: peak 1.239, undershoot 0.933 at 0.25 s, overshoot 1.019 at 0.47 s. The glyph scales with the platter; there is no separate glyph animation. | same, intercepted |
| Pill fade out | `CABasicAnimation` `opacity` 1 → 0 on `_UILiquidLensView`, **0.25 s**, timing function (0.42, 0, 0.58, 1) (ease in, ease out), added 13 ms before touch up | intercepted, identical |
| Leaving for an ordinary tab | the pill reappears lifted at the touched tab, `CABasicAnimation` `opacity` 0 → 1, **0.25 s**, (0.42, 0, 0.58, 1), from touch down; the lens then drops with the normal lift-out after the press | intercepted, identical |

The 1.25× glyph pop and 0.93× undershoot in `native_tab_roles_spec.md` are
this flex press and release of the whole circle, read from view frames.

## iPhone Duo rail

- Search activation (`duo-sim/search-activation`, warm round 2): the
  container appears at the circle's row (`28, 606, 414 × 48`) and rises with
  the keyboard (end `0, 374, 466 × 304`) to `24, 318, 418 × 48`. Its width
  grows 414 → 418 by the same rise fraction (0.407 at top 488.8 against 0.40
  widening).
- `.tabBarMinimizeBehavior` has no effect in the rail (first spec).

## Not measured

- Liquid Prism's search open and close are a design decision made with the
  owner, not a measurement. Native open collapses the bar and shows the field
  in the bar row before it rises; native close could not be sampled (below).
  In Liquid Prism the search circle's glass grows into the field and back,
  its glyph travelling to the field's leading magnifier, while the bar
  contracts and fades toward its tab circle (bottom bar) or the rail stays
  (Duo). One progress drives the field, its text and close button, and the
  bar: on open the keyboard inset over its last settled height (or the
  keyboard curve above when no height is known yet), on close the inset over
  its value when close began, and the keyboard curve alone without a software
  keyboard. The field's position is read from the inset in the same layout.
- The search close drop and the field's narrowing: the simulator's main thread
  stalls through them in every round (see Timing caveats). The probe's own
  per-frame cost (a layer walk and JSON per frame) is below a frame and cannot
  explain 0.4 to 1.2 s single stalls, but a run without the probe was not
  sampled. Use a physical phone to measure it.
- The housing-to-circle collapse during search open: mostly inside the stall
  after touch up; the samples that exist are consistent with the shared morph
  spring but were not fitted.
- The bottom accessory's move when search opens and closes (inside the
  stall).
- Any spring constant behind the AnimationKit morph: the values above are
  fits, not intercepted constants.
- Physical devices.
