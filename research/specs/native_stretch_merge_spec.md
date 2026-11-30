# Native interactive stretch, rubber-banding, and glass merging

Reference: SwiftUI `.glassEffect(.regular.interactive())`, `GlassEffectContainer(spacing:)`, and `.sheet` on iPhone Duo simulator, iOS 27.1 (Build 24A94232), 466 × 678 points at 3×. Probe isolated in `research/probes/native_stretch_merge_probe/`.

## 1. Interactive Liquid Glass stretch (`_UIFlexInteraction`)

### Directly captured constants (`UIKit._UIFlexInteractionSettingsDomain`)

| Variant | `associatedDimension` | `liftScalePoints` | `movementScalePts` | `movementMinScale` / `MaxScale` | `scaleDistanceThreshold` | Release spring (`response` / `dampingRatio`) | Tracking spring (`response` / `dampingRatio`) |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `ultraSmall` | 44 | 16 | 10 | 0.9 / 1.1 | 2000 | 0.400 s / 0.375 | 0.262 s / 0.625 |
| `small` | 44 | 16 | 10 | 0.9 / 1.1 | 6000 | 0.400 s / 0.375 | 0.262 s / 0.625 |
| `large` | 160 | 4 | 5 | 0.9 / 1.1 | 24000 | 0.360 s / 0.600 | 0.314 s / 0.625 |

### Directly captured size interpolation (`_UIFlexInteractionSpec.dynamicWithSize:`)

| Size (pt) | `liftScalePoints` | `scaleDistanceThreshold` | Release spring (`r` / `ζ`) | Tracking spring (`r` / `ζ`) | Measured press scale `s0` |
| --- | --- | --- | --- | --- | --- |
| 44 × 44 | 16.000 | 2000.0 | 0.400 s / 0.375 | 0.262 s / 0.625 | 1.36364 |
| 56 × 56 | 16.000 | 2000.0 | 0.400 s / 0.375 | 0.262 s / 0.625 | 1.28571 |
| 80 × 44 | 16.000 | 2000.0 | 0.400 s / 0.375 | 0.262 s / 0.625 | 1.20000 |
| 140 × 48 | 15.586 | 6620.7 | 0.367 s / 0.561 | 0.305 s / 0.625 | 1.11133 |
| 160 × 160 | 4.000 | 24000.0 | 0.360 s / 0.600 | 0.314 s / 0.625 | 1.02500 |
| 200 × 100 | 10.207 | 14689.7 | 0.360 s / 0.600 | 0.314 s / 0.625 | 1.05104 |
| 300 × 60 | 14.345 | 8482.8 | 0.360 s / 0.600 | 0.314 s / 0.625 | 1.04782 |
| 300 × 200 | 4.000 | 24000.0 | 0.360 s / 0.600 | 0.314 s / 0.625 | 1.01333 |

Exact interpolation rules recovered to 6 significant digits:

- When `longestSide <= 80`: uses `ultraSmall` (`liftScalePoints = 16`, release `0.400 s / 0.375`, tracking `0.262 s / 0.625`).
- Otherwise:
  - `tShort = clamp((shortestSide - 44) / (160 - 44), 0, 1)`
  - `tLong = clamp((longestSide - 44) / (160 - 44), 0, 1)`
  - `liftScalePoints = lerp(16, 4, tShort)`
  - `pressScale = 1 + liftScalePoints / longestSide`
  - `releaseResponse = lerp(0.400, 0.360, tLong)`, `releaseDampingRatio = lerp(0.375, 0.600, tLong)`
  - `trackingResponse = lerp(0.262, 0.314, tLong)`, `trackingDampingRatio = 0.625`

### Captured held drag equilibrium and fitted stretch law

| Element | Drag `(dx, dy)` | Measured `s0` | Measured `(sx, sy)` | `ds = (sx − sy) / 2` | `ds × max(w, h)` | Measured drift `(tx, ty)` |
| --- | --- | --- | --- | --- | --- | --- |
| 56 × 56 | (30, 0) | 1.28571 | (1.28858, 1.28285) | +0.00286 | +0.160 | (+0.161, 0.000) |
| 56 × 56 | (60, 0) | 1.28571 | (1.29828, 1.27315) | +0.01256 | +0.704 | (+0.711, 0.000) |
| 56 × 56 | (120, 0) | 1.28571 | (1.32109, 1.25034) | +0.03537 | +1.981 | (+1.986, 0.000) |
| 56 × 56 | (200, 0) | 1.28571 | (1.34903, 1.22240) | +0.06331 | +3.546 | (+3.550, 0.000) |
| 56 × 56 | (260, 0) | 1.28571 | (1.36986, 1.20157) | +0.08414 | +4.712 | (+4.714, 0.000) |
| 56 × 56 | (90, 90) | 1.28571 | (1.28610, 1.28533) | +0.00038 | +0.021 | (+1.367, +1.346) |
| 140 × 48 | (20, 0) | 1.11133 | (1.11197, 1.11069) | +0.00064 | +0.090 | (+0.090, 0.000) |
| 140 × 48 | (40, 0) | 1.11133 | (1.11263, 1.11003) | +0.00130 | +0.182 | (+0.188, 0.000) |
| 140 × 48 | (80, 0) | 1.11133 | (1.11417, 1.10849) | +0.00284 | +0.398 | (+0.398, 0.000) |
| 140 × 48 | (120, 0) | 1.11133 | (1.11950, 1.10316) | +0.00817 | +1.144 | (+1.151, 0.000) |
| 140 × 48 | (140, 0) | 1.11133 | (1.12201, 1.10065) | +0.01068 | +1.495 | (+1.500, 0.000) |
| 140 × 48 | (0, 120) | 1.11133 | (1.09811, 1.12455) | −0.01322 | −1.851 | (−0.021, +0.642) |
| 200 × 100 | (60, 0) | 1.05104 | (1.05199, 1.05010) | +0.00094 | +0.189 | (+0.196, 0.000) |

Key structural invariants observed directly:

1. **Exact cross-axis conservation**: `sx = s0 + ex - ey`, `sy = s0 + ey - ex` (diagonal `(90, 90)` yields `ex == ey`, hence `sx == sy == s0`, while `drift = (+1.367, +1.346)`).
2. **Exact drift-stretch coupling**: `driftX = sign(dx) * ex * width`, `driftY = sign(dy) * ey * height`.
3. **Two-regime resistance** per axis with breakpoint at the lifted half-extent (`half = axisExtent * s0 / 2`):
   - Inside half-extent: `insideRate = 0.0003 * liftScalePoints`
   - Outside half-extent: `outsideRate = 0.0195`
   - Asymptotically bounded by `maxStretch = 0.10` (`movementMaxScale - 1.0`) via hyperbolic rubber-banding (`PrismRubberBand`).

## 2. Native sheet upward over-drag rubber-banding (`UISheetPresentationController`)

Over-dragging a `.large` sheet upward (top margin `8 pt`, touch slop `10 pt`):

| Excess drag `x = \|dy\| − 10` (pt) | Measured `sheet_dy` (pt) | `f(x) = (x · 0.55 · 8) / (x · 0.55 + 8)` |
| --- | --- | --- |
| 3.00 | −1.333 | −1.368 |
| 5.00 | −2.000 | −2.047 |
| 10.67 | −3.333 | −3.385 |
| 20.00 | −4.667 | −4.632 |
| 32.33 | −5.667 | −5.518 |

Matches Apple's standard hyperbolic rubber-band law (`c = 0.55`, `d = limit`) within 1 physical pixel (0.333 pt). Release spring settles monotonically (critically damped, `response ≈ 0.40 s, bounce = 0`).

## 3. Native glass merging (`GlassEffectContainer` / `CASDFLayer`)

### Directly captured constants

- `GlassEffectContainer(spacing: S)` sets `CASDFLayer.smoothness = S`.
- Default when `spacing` is omitted: `CASDFLayer.smoothness = 8.0`.
- Each child glass surface registers as a `CASDFElementLayer` with `operation = "union"`.

### Measured contour geometry (two 60 × 60 pt circles, `R = 30`, center half-separation `c = R + gap / 2`)

| Case | `s` | `gap` | Measured rim `y` at midpoint | True `d = 0` (`y − 0.40`) | Normal-weighted quad `smin` (`p = 2`) |
| --- | --- | --- | --- | --- | --- |
| `s40-g20` | 40 | 20 | 0.00 | 0.00 | 0.00 |
| `s40-g12` | 40 | 12 | 15.00 | 14.60 | 14.11 |
| `s40-g6` | 40 | 6 | 18.67 | 18.27 | 18.17 |
| `s40-g0` | 40 | 0 | 21.67 | 21.27 | 21.12 |
| `s40-g-10` | 40 | −10 | 25.00 | 24.60 | 24.61 |
| `s60-g30` | 60 | 30 | 0.00 | 0.00 | 0.00 |

Exact merge onset occurs at `gap = s / 2` (`d1 = d2 = s / 4`).

Fitted law (matches full 2D contour across `gap = -10..+30` within ~0.2–0.5 pt while preventing artificial outer-perimeter bulging on overlapping shapes):

```glsl
float kEff = k * max(0.0, 0.5 * (1.0 - dot(n1, n2)));
float h = kEff > 0.0001 ? max(kEff - abs(d1 - d2), 0.0) / kEff : 0.0;
float d = min(d1, d2) - h * h * kEff * 0.25;
```

### Tint blending improvement over native

Native `GlassEffectContainer` switches abruptly between two differently tinted elements at the SDF Voronoi midpoint (`merge-tint-s40-g8.png`), creating a harsh seam in the liquid bridge. Liquid Prism instead blends per-member graded face colors in perceptual Oklab space using proximity-gated exponential softmax SDF weights (`tau = max(spacing * 0.9, 14)`), producing luminous, seam-free color gradients through the liquid neck with zero bleed when separated.

## 4. Native toolbar merging and tab bar rubber-band stretch

Directly captured on iOS 27.1 (Build 24A94232) via `testToolbarMerge` and `testTabStretch`:

- **Toolbar groups**: All toolbar capsules in a navigation/bottom bar share a single `CASDFLayer` with `smoothness = 12.0` (`operation = "union"` per capsule). At rest, adjacent capsules are separated by `8–14 pt` (`>= smoothness / 2 = 6 pt`); when one capsule grows on press/hold (`+8 pt` per side), the gap drops below `6 pt` and the capsules smoothly kiss/merge.
- **Tab bar pull stretch**: `_UITabBarItemPlatterView` carries its own `_UIFlexInteraction`; the selection lens (`_UILiquidLensView`) is a child with identity flex values, so it inherits the platter transform rigidly. Captured with `testTabPullSweep` (3 tabs, 274 × 62) and `testTabPullSweepFive` (5 tabs, 338 × 62) on a standalone horizontal `UITabBar`, touch down on the first tab at `(51, 31)` in platter coordinates:

| Pull `(dx, dy)` | Platter `(sx, sy)` (3 tabs, `s0 = 1.0516`) | Strain | Drift |
| --- | --- | --- | --- |
| (−30, 0) | (1.0525, 1.0507) | `ex = 0.0009` | (−0.23, 0) |
| (−60, 0) | (1.0541, 1.0491) | `ex = 0.0025` | (−0.68, 0) |
| (−100, 0) | (1.0586, 1.0446) | `ex = 0.0070` | (−1.92, 0) |
| (0, −45) | (1.0491, 1.0541) | `ey = 0.0025` | (0, −0.15) |
| (0, −90) | (1.0440, 1.0592) | `ey = 0.0076` | (0, −0.47) |
| (0, −180) | (1.0338, 1.0694) | `ey = 0.0178` | (0, −1.11) |
| (0, −300) | (1.0201, 1.0831) | `ey = 0.0315` | (0, −1.95) |
| (−90, −90) | (1.0499, 1.0533) | `ex = 0.0059`, `ey = 0.0076` | (−1.61, −0.47) |

  The five-tab bar reproduces the same strain per point on both axes, so the rate does not depend on bar width. Fitted law: strain accumulates at `3.0e-5` per point while the pointer is still over the platter's resting bounds along that axis (measured from the touch-down point to the edge it is heading for) and at `1.13e-4` per point beyond that edge (`9.5e-5` for the 48 × 162 vertical rail). `sx = s0 + ex − ey`, `sy = s0 + ey − ex`, `drift = sign · (ex · width, ey · height)`.
- **Pill overshoot**: the lens passes the first or last slot by about `4.2 pt` at a `60 pt` excess for both 88.7 pt and 66 pt slots, fitted as `excess / (1 + 0.22 · excess)` in points.
- **Lens rim on dark content**: over a pure black backdrop the lifted lens rim reads `(0, 0, 0)`; its highlights are refracted backdrop, not an added glint. Liquid Prism 1.1.0 scaled the lens rim light by backdrop luminance to match; that left the held pill without an outline in dark apps, so the rim light is constant again and this difference from native is deliberate.

## 5. Native glass entry and exit

Captured on iOS 27.1 (Build 24A94232) with `testGlassTransitions`: a
`GlassEffectContainer(spacing: 20)` holding a 60 × 48 capsule and a second one
inserted and removed beside it (`HStack(spacing: 10)`), sampling every
`CASDFElementLayer` per frame. SwiftUI drives the layers directly; no
`CAAnimation` is attached.

| Variant | New glass | Neighbour |
| --- | --- | --- |
| Default, with or without `glassEffectID` | Starts at `0.2×` on the neighbour's centre, travels to its own frame | Scale pulse to `1.245×` |
| `.materialize` | In place, `1.2×` to `1×`, opacity `0` to `1` | Unchanged |
| `.identity` | Appears at full size at once | Unchanged |
| Default outside a `GlassEffectContainer` | Appears at full size at once | Unchanged |

Every variant slides the neighbour to its new layout position on the
transaction's animation.

### Timing

- `withAnimation` default: layout, the materialize scale and its opacity follow a critically damped spring, response `0.50 s` (fit rms `0.002`).
- Default exit: scale runs `1` to `0.2` on a spring of response `0.49 s`, damping ratio `0.71` (rms `0.0004`), SwiftUI's `.bouncy`; it undershoots to `0.167×`. The centre heads for the neighbour's current centre on about the same spring (response `0.55 s`, ratio `0.63` against the moving target). Content opacity is one minus the scale progress.
- Default entry: scale runs `0.2` to `1` with a `17 %` overshoot; fitted response `0.39 s`, ratio `0.50` for scale and `0.58` for the centre (rms `0.013` and `0.008`). Liquid Prism uses one spring, response `0.39 s`, bounce `0.46`.
- Neighbour pulse, the same on entry and exit. Measured: `+0.245` at `0.19 s`, `−0.056` at `0.45 s`, `+0.012` at `0.70 s`. Fitted: `0.447 · e^(−5.23τ) · sin(10.85τ)` with `τ = t − 0.065 s` (rms `0.009`), which peaks at `0.234` near `0.17 s`. Liquid Prism keeps the fitted shape and scales it to the measured `0.245` peak. The width swells slightly more than the height after the peak (`1.234` against `1.197` at `0.22 s`); Liquid Prism scales both axes alike.
- Under `withAnimation(.linear(duration: 2))` every value is linear in the animation's progress and the neighbour does not pulse, so the overshoot and the pulse belong to the spring, not to the transition.

### Not reproduced

- With two shapes inserted at once the second waits on the first shape's centre for about `0.3 s` before leaving. Liquid Prism starts every entering shape at once.
- Liquid Prism's materialize keeps its own 280 ms spring and content blur, and adds only the measured `1.2×` scale.
- Native glass outside a `GlassEffectContainer` appears at once. Liquid Prism materializes it.

