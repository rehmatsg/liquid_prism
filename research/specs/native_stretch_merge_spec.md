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
- **Tab bar pull-outside stretch**: Pulling the tab pill past the start/end or cross-axis outside `_UITabBarItemPlatterView` rubber-bands the pill past the endpoint and stretches/drifts the entire tab bar housing toward the pointer (e.g. pulling `-90 pt` past top stretches height `+2.5 pt`, shifts `-2.5 pt` along axis, and compresses cross-axis `-1.0 pt`; pulling `-90 pt` cross-axis stretches width `+1.0 pt` and shifts `-1.0 pt` toward the pointer).

