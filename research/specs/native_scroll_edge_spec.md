# Native scroll edge effect

Direct measurements of iOS's scroll edge effect, the softening of content
scrolled under a bar, taken with `research/probes/native_scroll_edge_probe` on the iPhone
17 simulator (iOS 27.0, build 24A434, 3x) in light appearance. The fixture is
a SwiftUI `NavigationStack` with an inline title, one leading and two trailing
glass bar buttons, and a `ScrollView` with `.scrollEdgeEffectStyle(.soft)` or
`.hard` for its top edge. The navigation bar frame is 62–116 pt (status bar 62,
bar 54); its 44 pt capsules sit at 62–106 pt.

Layer values come from the view hierarchy (`CAFilter` inputs, gradient
layers, mask images). Pixel profiles come from screenshots over 2 pt
black/white stripes: the local mean gives the fade toward the background and
the local amplitude the attenuation of the blur. 2 pt stripes cannot resolve
a blur wider than about 1 pt, so the heavy blur's radius is the layer value.

## Composition

Both variants draw the effect with three things:

| Part | Soft | Hard |
| --- | --- | --- |
| Heavy blur: `CABackdropLayer`, `gaussianBlur` radius 16, captured at scale 0.25, composited at **opacity 0.5** | Masked by an axial gradient with alpha 1 at **34%** of the strip falling **linearly** to 0 at its end | Unmasked: constant to the bar's edge |
| Light variable blur: `CABackdropLayer`, filter `blur` with `inputMaskImage` (1 × 384), `inputFade`, and a "blur fill" (radius 16, lighten 0.6, darken 0.4, normal 0.25) | `inputRadius` **1.5**; mask full to **37%**, zero from **96%**; `inputFade` true | `inputRadius` **2**; mask full to **56%**, falling to a **0.247** floor at the end; `inputFade` false |
| Edge | Reaches **40 pt below the bar frame** (156 pt total; 50 pt below the capsules) | Ends at the bar frame (116 pt) with a **1/3 pt hairline**: black at **10%** in light, white at **10%** in dark |

The container is 402 × 156 pt (soft) or 116 pt (hard). The effect's layers
do not change between rest and scrolled: content simply scrolls beneath them.
A `captureOnly` backdrop in the content hierarchy shares its capture group
with the effect's blur.

## Dark appearance

The same fixture in dark appearance (black background) keeps the structure
and changes the weights: the heavy blur composites at **opacity 0.6** (0.5 in
light) and the blur fill swaps its sides, darken 0.6, lighten 0.4, normal 0.
The masks, radii, extents and hairline are unchanged. Measured over the
stripes, the fade toward black is 0.57–0.59 at the top of the soft strip,
0.50 at 79 pt, 0.34 at 100 pt and 0.19 at 109 pt; the hard strip holds 0.54
to its edge. Liquid Prism keeps one default of 0.5 for the fade and the haze
in both appearances, half a step under native dark; `GlassScrollEdgeStyle`
raises either.

## Mask curve

The variable blur's mask ramp, read from the dumped mask image, fits
smoothstep (3t² − 2t³) with an RMS error of 0.013 over the soft ramp
(cubic-bezier(.33, 0, .67, 1) 0.013, cosine 0.016, smootherstep 0.040,
linear 0.066). The hard ramp onto its 0.25 floor fits cosine or smoothstep at
0.021–0.022. `GlassFadeCurve` is smoothstep.

| t | soft mask | hard mask |
| --- | --- | --- |
| 0 | 1.00 | 1.00 |
| 0.25 | 0.85 | 0.87 |
| 0.5 | 0.52 | 0.59 |
| 0.75 | 0.17 | 0.33 |
| 1 | 0.01 | 0.25 |

## Pixel profile (light, white background)

| y (pt) | soft fade | soft blur | hard fade | hard blur |
| --- | --- | --- | --- | --- |
| 0–24 | 0.50–0.55 | full (2 pt stripes gone) | 0.57–0.61 | full |
| 40–60 | 0.47–0.49 | full | 0.56 | full |
| 80 | 0.41 | full | 0.56 | full |
| 100 | 0.30 | attenuation 0.04 | 0.57 | attenuation 0.06 |
| 110 | 0.19 | 0.19 (σ ≈ 0.4 pt) | 0.56 | 0.14 (σ ≈ 0.45 pt) |
| 114 | 0.15 | 0.27 | 0.54 | 0.19 (σ ≈ 0.4 pt) |
| 116 | — | — | 0 (hairline) | none |
| 124 | 0.20 | 0.56 | — | — |
| 132 | 0.18 | 0.80 | — | — |
| 140 | ≈0 | ≈1 | — | — |

Rows 26–38 are contaminated by the status bar's time and are omitted. The
soft fade's 0.50 at the top and its half-value near 106 pt match a 0.5
opacity following the smoothstep mask; the hard fade is flat to the edge. The
hard blur's attenuation at the edge, 0.19, is what a 0.5 pt sigma leaves of
2 pt stripes: a quarter of the 2 pt radius, the mask's floor.

## What Liquid Prism takes from this

`GlassScrollEdgeStyle` defaults: variable blur sigma 3 (hard 4), falloff 98
pt of a 156 pt strip (hard 51 of 116), reach 50 pt past the bar (hard 0), fade
opacity 0.5, haze 32 at 0.5 masked linearly from 34% (hard constant), hard
floor 0.25 with the fade held flat and a one-pixel hairline (10% black in
light, 10% white in dark). The blur-fill opacities (lighten 0.6, darken 0.4, normal 0.25 in light; darken
0.6, lighten 0.4, normal 0 in dark) are reproduced only as the measured net
fade toward the background. The
reveal over the first points of scroll is this package's, not native.

## Edge sampling and width

Measured on 2026-11-16 with `research/probes/native_edge_sampling_probe` (SwiftUI
`.scrollEdgeEffectStyle(.soft)`, iOS 27.1 simulator on the folded iPhone Duo,
466 × 678 pt at 3x, plus macOS 27.2) and its Flutter twin
`research/benchmarks/edge_probe_main.dart` on the same simulator. Evidence:
`_research/edge_sampling/` (local).

Direct, from the layer tree: every native scroll edge blur sets
`inputNormalizeEdges = true` on its `gaussianBlur`/`blur` filter, with
backdrop `marginWidth` 0 (iOS soft `Replay` radius 16 at scale 0.25 and
`Pocket` radius 1.5; macOS soft and hard alike). Samples past the strip, at
the screen edge or past its inner end, are dropped and the rest reweighted.

Fitted, from 4 pt black lines on white normalised per row against all-white
and all-black frames, over rows 0–40 pt:

- Edge handling: renormalise fits best (RMS 0.0084), then mirror (0.0103),
  then clamp (0.0211). A line touching the edge keeps 0.28 of its contrast at
  the edge row; clamping (repeating the edge row) leaves 0.40 or more.
- Width: lines 8–32 pt from the edge spread to 7.7–8.3 pt FWHM (a sharp 4 pt
  line reads 3.7), a Gaussian of sigma about 3 pt. The row-0 response to lines
  8–96 pt away falls like a sigma of 33–38 pt at weight about 0.55. Both
  follow the rule that a native blur radius is half its sigma
  (`native_defaults.md`), which this spec had first read as radius = sigma.

Liquid Prism before and after (same simulator, RMS of the line profile
against native over 0–120 pt): line 8 pt 0.151 → 0.022, 16 pt 0.150 → 0.020,
32 pt 0.142 → 0.012; FWHM 4.3 → 7.0–7.7 pt; edge-row contrast of a line at the
edge 0.79 → 0.46. Native keeps lower contrast over its top 30 pt (0.21
against 0.31): its blur fill's lighten/darken blend, which this package draws
only as a net fade.

## Bottom edge

Measured on 2026-12-23 with `research/probes/native_scroll_edge_probe/bottom.sh`
on the iPhone 17 Pro simulator (iOS 27.0, 402 x 874 pt at 3x). The scenes are a
`ScrollView` or `List` under a two-item or one-item `.bottomBar` toolbar, a tab
bar or a `.safeAreaBar`, at the top, middle and end of the scroll, in light and
dark. Each `ScrollEdgeEffectView` names the effect it resolved to, and the
screenshots agree with the names.

| Style | Top edge | Bottom edge |
| --- | --- | --- |
| Not set, or `.automatic` | `thinFilm(floating)`, the hard look | `empty`: nothing is drawn |
| `.soft` | `soft` | `soft` |
| `.hard` | `thinFilm(floating)` | `thinFilm(floating)` |

- Without a bottom bar there is no bottom effect view at all. With one, the
  view covers the bar plus 40 pt: 126 pt for a toolbar, 133 pt for a tab bar.
- The Settings app keeps its rows sharp under its bottom search field too.
- The soft bottom effect is a radius 16 blur at opacity 0.5 (0.6 in dark) under
  a linear mask with no plateau, and the variable blur of the top edge under a
  smoothstep mask with none either. Both cover the last 120 pt of the window
  whatever the bar's height: a 174 pt bar has a 214 pt view and the same 120 pt
  strip.
- With the keyboard up, the view and its 120 pt strip end 40 pt below the
  keyboard's top instead, behind its rounded corners.

Prism draws nothing there by default either, and offers the soft effect alone,
with the same strip and the same place above the keyboard. Fade toward white over
black content:

| y (pt) | native soft | native hard | Prism |
| --- | --- | --- | --- |
| 768 | 0.02 | 0 | 0.01 |
| 796 | 0.15 | 0.53 | 0.13 |
| 810 | 0.22 | 0.53 | 0.21 |
| 824 | 0.31 | 0.53 | 0.29 |
| 852 | 0.43 | 0.53 | 0.42 |
| 873 | 0.46 | 0.53 | 0.47 |

The largest difference is 0.027 under a toolbar, 0.024 under the tall bar and
0.020 above the keyboard.

## Hard hairline

Measured on the iOS 27 simulator at 3x, top bar, `.safeAreaBar` accessory and
bottom toolbar alike:

- A plain `CALayer` (delegate `_UIScrollEdgeEffectLayerDelegate`), the third
  sublayer of the effect after the two backdrops. It is 1/3 pt tall and sits
  inside the bar frame, ending exactly at its edge (115.667–116 for the top
  bar; along the top of the effect for bottom bars).
- `backgroundColor` sRGB `(0, 0, 0, 0.1)` in light and `(1, 1, 1, 0.1)` in
  dark; opacity 1, no compositing filter, no filters.
- Plain source-over in gamma-encoded sRGB, drawn over the effect: 200 → 180
  in light and 58 → 78 in dark. Linear-light blending (190 and 103) is ruled
  out. Content below the line is untouched.
- It never animates: identical at rest, scrolled and scrolled back, with no
  animation keys over about 120 traced frames each way.

Liquid Prism draws the same colours a device pixel thick at the far side of
the edge. Its hairline follows the package's reveal; native shows it at rest.
Evidence: `_research/hard_hairline/`; probe: `research/probes/native_scroll_edge_probe/hairline.sh`.

Not verified: whether the native glass bar buttons sample the content before
or after the effect. Over the stripes both read as frosted grey, and the
colour-band capture landed before the scroll settled. Liquid Prism gives its
glass the content before the effect by design; a flat colour under a native
capsule would settle it.

Raw dumps, mask images and screenshots are under `_research/scroll_edge/`
(local evidence, not shipped).
