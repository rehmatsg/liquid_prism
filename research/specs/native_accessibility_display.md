# Native Reduce Transparency and Increase Contrast

What iOS 27.1 changes in Liquid Glass chrome and controls when
Settings > Accessibility > Display & Text Size > Reduce Transparency
(`UIAccessibility.isReduceTransparencyEnabled`) or Increase Contrast
(`UIAccessibility.isDarkerSystemColorsEnabled`, Flutter's
`MediaQueryData.highContrast`) is on.

## Captures

iOS 27.1 simulator, iPhone Duo folded, so the navigation bar and toolbar sit
in the vertical rail on the right; lossless 3x screenshots, 1398 x 2034
pixels, 8-bit sRGB. Each scene was captured three times: `base` (neither
setting), `rt` (Reduce Transparency only) and `ic` (Increase Contrast only),
in light and dark appearance, over three backdrops: `stripes` (eight
full-height colour stripes, hue i/8, saturation .9, brightness alternating
.95 and .45), `white` and `black`.

| Scene | Content |
| --- | --- |
| `bars` | SwiftUI `NavigationStack`, inline title, leading back chevron, trailing share and ellipsis (one shared capsule) and a `.confirm` button; bottom toolbar with trash and folder (one capsule) and a `.glassProminent` compose button |
| `tabs` | `TabView` (four tabs, the first selected) with the same navigation buttons |
| `controls` | switches on/off, enabled and disabled; a slider and a disabled slider; segmented pickers enabled and disabled; `.glass` and `.glassProminent` buttons enabled and disabled |
| `list` | the `bars` scene over a plain `List`, scrolled to the top |

The probe is `research/probes/native_state_probe` on
`origin/research/native-state-probe` (`--scene bars|controls`, `--bg`,
`--list`, `--bottom`). The `tabs` scene was added to the probe for these
captures and is not in that commit. Captures are local evidence and are not
in the repository. Values below are means of a box of pixels inside each
element, away from glyphs, as `(r, g, b)` in 8-bit sRGB.

## Reduce Transparency

### Bar background

The rail gets an opaque bar background that does not exist without the
setting. Without it the rail shows the backdrop (and a scroll edge effect only
under the status bar).

| | Light | Dark |
| --- | --- | --- |
| Rail background | (255, 255, 255) | (0, 0, 0) |
| Rail hairline, one device pixel at its leading edge | (230, 230, 230) | (25, 25, 25) |
| Horizontal bar background (`list`, scrolled to the top) | (255, 255, 255) | (0, 0, 1) |
| Its bottom hairline, one device pixel | (230, 230, 230) | (25, 25, 25) |

Both are the same over every backdrop: nothing behind shows through. The rail
background starts 6.3 points before the leading edge of the rail's buttons
(device x 1161 for buttons starting at 1180) and runs to the screen edge. The
hairline is the existing hard scroll edge hairline, 10% black (light) or 10%
white (dark) at one device pixel
([native scroll edge spec](native_scroll_edge_spec.md)). The horizontal bar
background ends at 81.7 points (device row 245, the hairline) with the list
scrolled to the top: the bar background shows at rest, not only once content
scrolls under the bar.

### Glass buttons, capsules and the tab bar

Regular glass becomes an opaque fill. Over a white backdrop the base glass is
249, so in light appearance the change is only visible over darker content.

| Element | Light: base / rt over white | over black | over stripes (purple) |
| --- | --- | --- | --- |
| Back button, nav capsule, toolbar capsule, tab bar | 249 / 255 | 130 / 255 | (225, 124, 255) / (255, 253, 255) |
| Glass button (`controls`) | 249 / 255 | 130 / 250 | (255, 137, 114) / (255, 248, 240) over red |
| Disabled glass button | 249 / 255 | 130 / 250 | (164, 255, 65) / (244, 255, 226) over green |

| Element | Dark: base / rt over white | over black | over stripes (purple) |
| --- | --- | --- | --- |
| Back button, nav capsule, toolbar capsule, tab bar | 182 / 20 | 31 / 20 | (168, 39, 255) / (25, 18, 32) |
| Glass button (`controls`) | 182 / 20 | 31 / 20 | (245, 52, 34) / (50, 13, 6) over red |

The rt fill is a fixed luminance: white (255) in light, 20 in dark. Over a
saturated backdrop a little of its chroma survives (2 levels in light, up to
30 levels in dark over saturated red), so the native material is not a
perfectly flat colour; over neutral backdrops it is. Over white and black in
the rail the fill does not change at all.

Prominent glass (`.glassProminent`, the `.confirm` role) becomes the opaque
accent: (0, 136, 255) in light and (0, 144, 255) in dark over every backdrop,
the system blue itself, where base glass shows (0, 105, 205) over black. The
disabled prominent button becomes an opaque grey: 226 (light; 223 over black)
and 45 (dark), with its label at 149 (light) and 96 (dark).

Glyphs keep their colours: black chevrons and labels in light, white in dark,
white on prominent buttons. Disabled glass labels read 173 to 178 in light and
71 in dark.

### Outline and shadow

The glass rim stays. In light appearance the dark exterior rim reads as a
grey hairline once the fill is white:

| Light, rt, back button | Over white backdrop | Over black backdrop |
| --- | --- | --- |
| Side edge, the two device pixels at the contour | 217, 177 | 196, 136 |
| Top edge | 248, 231 | |
| Bottom edge | 228 | |

The base capture over white has the same side values (216, 175): this is the
glass's existing exterior rim, not a new outline. It still reads the content
behind the opaque bar background (darker over a black backdrop), so it is
composited against the backdrop, not the bar. It is darkest on the sides and
faint at the top.

In dark appearance there is no line on the sides. The top and bottom carry the
glass's rim light: 43, 65, 51 over the 20 fill for three device pixels, then an
inner glow fading from 32 to the fill within about 4 points (base: 50, 75, 62
over a 35 to 43 face).

The exterior shadow stays in light appearance: 252 to 253 directly below the
buttons and the tab bar on the white bar background.

### Tab bar selection

| | Light | Dark |
| --- | --- | --- |
| Housing (rt) | 255 | 20 |
| Selection pill (rt) | 237 | 0 |
| Selection pill (base over white / black) | 234 / 98 | 142 / 10 |

The pill is a flat opaque grey (light) or black (dark) inside the opaque
housing, over every backdrop. The selected icon stays the accent
(0, 136, 255) in light and (0, 145, 255) in dark; unselected icons are 16 on
white (light) and 245 (dark).

### Unchanged

Switches, sliders and segmented controls are identical to base in every
appearance and backdrop: their tracks are fills, not glass, and the resting
thumbs are opaque already. The segmented track is (245, 245, 246) over white
and (8, 8, 9) over black in light in both captures.

## Increase Contrast

### Palette

| Colour | Light: base → ic | Dark: base → ic | Where |
| --- | --- | --- | --- |
| Blue | (0, 136, 255) → (30, 110, 244) | (0, 145, 255) → (92, 184, 255) | slider fill, selected tab icon |
| Green | (52, 199, 89) → (0, 137, 50) | (48, 209, 88) → (74, 217, 104) | switch on track |
| Switch off track | (60, 60, 67) at .298 → .698 | (235, 235, 245) at .298 → .549 | solved from the white and black backdrops |
| Segmented track | (118, 118, 128) at about .07 → .12 | at .137 → .188 | solved the same way |
| Segmented thumb (dark, over black) | 90 → 113 | | |
| Grouped cell (dark `list`) | | (28, 28, 30) → (36, 36, 38) | |
| Row separator (`list`) | 232 → 232 | (56, 56, 59) → (60, 60, 63) | |

Labels stay black and white. The switch off track at base is exactly
`tertiaryLabel` ((60, 60, 67) at .298 light, (235, 235, 245) at .298 dark).

### Glass

Glass becomes more opaque. Over white and black the regular face reads:

| | Light base | Light ic | Dark base | Dark ic |
| --- | --- | --- | --- | --- |
| Over white | 249 | 250 | 182 | 45 |
| Over black | 130 | 182 | 31 | 27 |
| Over stripes (purple) | (225, 124, 255) | (229, 182, 255) | (168, 39, 255) | (65, 17, 98) |

Read as a face `a × C + (1 − a) × backdrop`, light goes from about
a = .53, C = 244 to a = .73, C = 248, and dark from a body that lightens a
white backdrop to 182 to one that holds it at 45 (a = .93, C = 29). The dark
change is large: dark glass over a light backdrop turns dark.

Prominent glass takes the high-contrast accent at nearly full opacity:
(29, 109, 243) over white and (20, 93, 220) over black in light; (94, 185, 255)
and (89, 183, 255) in dark. Its dark glyph turns black on the light blue.

The tab bar selection pill (light) reads 235 over white and 157 over black
(base 234 and 98); in dark 22 and 6 (base 142 and 10).

The light side rim is unchanged (217, 177 over white). In dark the rim light
is slightly lower (47, 71, 57 over a 30 to 38 face).

## How Liquid Prism follows Reduce Transparency

`PrismColorResolver.of` resolves the setting once: `PrismThemeData.reduceTransparency`,
else `PrismSystemChrome.reduceTransparency` (live). `PrismRecipe.resolve`
turns it into `PrismRecipe.opaque`, the fill every surface paints instead of
glass (`NativeOpaqueGlass` in `lib/src/rendering/recipe.dart`).

| Part | Measured | Liquid Prism |
| --- | --- | --- |
| Glass fill | 255 light, 20 dark; up to 30 levels of backdrop chroma survive over saturated colour | `NativeOpaqueGlass.fill`: flat 255 and 20, no backdrop |
| Prominent glass | the opaque accent | the material tint over the fill (the accent itself when it is opaque) |
| Disabled prominent | 226 light, 45 dark | `NativeOpaqueGlass.disabledProminent` |
| Rim | light: dark line 38.7 levels·pt on the sides, 10 at the top; dark: rim light at top and bottom only (peak 65 over 20), plus an inner glow | `PrismOpaqueRim`: a 2/3-point stroke whose strength follows a vertical gradient over the corner radius, side and top strengths fitted to the light measurements and the dark peak; no inner glow |
| Shadow | kept | the surface's exterior shadow, unchanged |
| Selection pill | 237 light, 0 dark | `NativeOpaqueGlass.selection`; a custom `PrismSelection.color` is laid over the opaque fill |
| Bar background | 255 light, 0 dark, hairline 10% at one device pixel, at rest | a navigation `PrismScrollEdge` paints its colour (else `NativeOpaqueGlass.bar`) and the hard hairline, faded in by the package's reveal like the hard hairline |
| Edge blurs | (no capture) | `PrismEdgeBlur` and `PrismScrollEdge.fade` drop blur and haze and keep their fades |
| Switches, sliders, segmented, resting thumbs | unchanged | unchanged |

No surface in this mode builds a `RenderPrismSurface`, so it adds no backdrop
filter layer and takes no part in a `PrismGroup`.

Offscreen macOS harness (`research/benchmarks/gpu_bench_main.dart`,
`ax-rt-*` scenarios, Impeller Metal, 2x, 8-bit sRGB) against these captures,
fills only (8-bit levels, largest channel difference):

| Element | Over white and black | Over stripes |
| --- | --- | --- |
| Back button, nav capsule, tab bar, confirm, prominent | 0 to 2 | 2 (light), 12 (dark: native keeps backdrop chroma) |
| Glass button, disabled glass button | 0 (white), 5 (light over black: native 250) | 15 to 30 (native backdrop chroma) |
| Disabled prominent | 0 to 3 | 16 to 17 (native backdrop chroma) |
| Selection pill | 0 | 0 to 9 |
| Bar background | 0 | 0 |
| Rim, light (white backdrop) | sides 216, 217 at 2x against 217, 177 at 3x: 38.5 levels·pt against 38.7; top 10 against 10.3 | |

Remaining differences, all deliberate or unmeasured:

- Native lets a little backdrop chroma through the opaque fills; Liquid Prism
  paints them flat.
- Native shows the bar background at rest; Liquid Prism fades it in with
  the scroll edge's reveal, as it already does for the hard hairline.
- Native gives the vertical rail an opaque background column with a hairline
  at its leading edge; Liquid Prism has no rail background element, so in the
  rail only the scroll edge strip is opaque.
- The dark inner glow under the rim light is not drawn.

Needs native measurement (left on the nearest measured value): the sidebar
(uses the bar background), clear glass (uses the regular fill), lifted lenses
such as a held tab pill or dragged switch thumb (use the glass fill), search
and text fields (use the glass fill), and the bar background behind a bar that
is not in the rail (uses the measured title bar).

## How Liquid Prism follows Increase Contrast

The flag is `MediaQueryData.highContrast`, read once per surface through
`PrismColorResolver` (the same read that picks `CupertinoDynamicColor`
high-contrast variants) and handed to `PrismRecipe.resolve`; `PrismTheme.colorsOf`
reads the same resolver.

| Part | Measured | Liquid Prism |
| --- | --- | --- |
| Light regular glass | 250 over white, 182 over black | `PrismRecipe.withTint` uses amount 1 (`GlassTint.increasedContrast`), the most tinted Liquid Glass setting: 253 to 254 and 178. The amount wins over `PrismThemeData.glassTint` and the device setting. |
| Dark regular glass | 45 over white, 27 over black | amount 1 with a fitted face, fill .88 at gray .104 (`GlassTint.increasedContrastDarkFill`, `increasedContrastDarkGray`): 45 and 27 |
| Selection pill | light 235 / 157, dark 22 / 6 | follows the housing: light 236 / 151, dark 21 / 5 |
| Blue prominent glass | light (29, 109, 243) / (20, 93, 220), dark (94, 185, 255) / (89, 183, 255) | the high-contrast blue with a tint matrix fitted to these four values (`contrastTintMatrices`): within 2 levels |
| Dark prominent label | black | black |
| Palette | blue, green, switch off track (`tertiaryLabel`) | `PrismColors(highContrast: true)`: exact |
| Rim | light unchanged, dark slightly lower | unchanged |

The fitted values assume the face is `k × L + b` per channel over the graded
backdrop luminance `L`, which reproduces the base blue prominent glass from
its decoded matrix within a level. The offscreen harness (`ax-ic-*`) gives,
against these captures over white and black: regular glass 0 to 4 levels,
the pill 1 to 6, prominent 0 to 2, switches, slider and segmented track 0 to 1
(the dark segmented track keeps its existing 6 to 7 level difference), and
the disabled prominent button 8 (light) and 14 (dark), which keeps its
standard grey matrix.

Needs native measurement (left on the standard value): accents other than
blue and green, secondary and quaternary labels, fills and separators; tint
matrices for other high-contrast accents and for clear glass (they use the
generic fallback); the disabled prominent matrix; how Increase Contrast and a
device Liquid Glass setting combine; and the selected tab foreground.

## What the captures cannot tell

- How either setting changes glass while it is pressed or lifted (held tab
  pill, dragged slider or switch thumb, pressed button): only resting states
  were captured.
- The sidebar, sheets, menus, search fields and text fields: not in the
  capture set.
- A horizontal (non-rail) bar or tab bar on a phone that is not folded, and
  a bottom toolbar outside the rail; the horizontal bar background was seen
  only in the `list` scene's title bar.
- Clear glass under either setting: every capture uses regular glass.
- Accents other than blue and green, and secondary, tertiary or quaternary
  labels and fills other than those listed, under Increase Contrast.
- Both settings on at once.
- Wide-gamut values: screenshots are 8-bit sRGB.
- Animation: whether native cross-fades when a setting changes.
