# Rendering and performance

Liquid Prism draws glass entirely in Flutter. Impeller's shader filters provide
live backdrop refraction; `Prism.isShaderSupported` reports that capability.
Renderers without them, such as web and Android with Impeller turned off, use a
frosted fallback retaining content and interaction. Glass does not use platform
views or an OS-native glass renderer. The separate iOS plugin presents popup
menus using UIKit. iOS and Android are the supported platforms. Desktop and web
compile and run, desktop with shader glass under Impeller and web on the
frosted fallback, but they are not built or tested in CI and are not part of
the support contract. See [platform integration](platform_integration.md).

## Composition

Put glass over content already painted in the same scene. A flat background cannot
show much refraction. Ordinary surface content stays sharp. The lifted tab pill separately refracts
its selected icon/label near the rim.

A layer that opens its own render pass gives a backdrop filter only that
pass's contents. Glass still works inside one when the page behind it is
painted in the same pass: a whole page that fades, is masked or filtered, or
the page of a Cupertino sheet, keeps its glass. Glass is cut off from its
backdrop in two cases: nothing is painted behind it inside the layer (an
`Opacity` or filter wrapped around the glass itself, or around a panel smaller
than the screen), or the layer moves its contents after drawing them (a
`Transform` with a `filterQuality` that scales or moves the page). There a
surface draws a flat face instead: its tint with a hairline rim and its
shadow, without blur, refraction or rim lighting, and a group under the layer
draws each member that way. The glass returns on the first frame without the
layer, for example when a fade reaches full opacity. A fade that a glass
surface puts around its own content never cuts off glass inside it. These layers isolate the backdrop:

- `Opacity` or `FadeTransition` below full opacity, including `showDialog`
  fades and Material fade or zoom page transitions
- `ShaderMask`, `ColorFiltered` and `ImageFiltered`
- `BackdropFilter`
- `ClipRect`, `ClipRRect`, `ClipRSuperellipse` or `ClipPath` with
  `Clip.antiAliasWithSaveLayer`

The flat face keeps controls visible through a fade, but it is not glass.
Debug builds report the first such ancestor once per surface. Glass inside
another surface's content is not reported: that surface's own content fade is
expected. Fade glass with `PrismVisibility` or `PrismVisibility.driven` instead.
Both are exported by `package:liquid_prism/liquid_prism.dart`. Presence travels in the recipe:
shader slot `u_state.z` carries absence (1 − presence, so the zero default stays
fully present) and premultiplies the output, shadows scale with it, and frost
(a separate backdrop pass) grows with presence. Materializing also grows the
lens and dispersion; a plain fade (`materialize: false`) keeps the full lens. A `PrismVisibility`
also hands its glass a scale and drift, applied like press scaling to the
contour, clip, shadow and content rather than as an ancestor transform. Content fades and unblurs in
the glass's own child wrappers. Glass nested inside the content of a fading
surface sits under that content fade while it runs.

Smooth rectangles and capsules use Flutter's continuous-corner clipping and
scalar shader passes. Circles retain their circular contour. Selected pills apply
an independent blur and color adjustment beneath foreground content; held tabs additionally use the glyph refraction pass.
That pass clips to the pill inside its filter and applies the housing's flex
scale beneath it. Impeller places a filter layer on whole device pixels, so a
clip that follows the pill or an animating ancestor scale makes the filtered
glyphs pop between pixels against the unfiltered ones.

Default regular glass also draws an inner ring shadow and a negative edge
highlight. Shadow inputs were extracted from the iOS Simulator; the compositor
mapping and its measured limits are described in [native shadows](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_shadows.md).

Regular frost follows the device Liquid Glass setting as native does (see
[native defaults](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_defaults.md)): the backdrop stays sharp under a wide
blur fill that is blended twice, lighten (darken in dark appearance) and then
normally, the normal share growing with the setting until the fill covers the
face. Surfaces taller than 64 points add a size-scaled base blur, and in dark
appearance a bleed that lightens the finished face. Clear frost keeps its own
curve: no pass at zero, one light blur through the middle settings, and a
12-point fill fading in above the middle.

The wide fill is blurred once per frame for all the glass that shares a
backdrop, not once per surface, and each surface's own pass blends it in.
Glass painted one after another, such as a row of buttons, shares that blur
automatically. Content painted between two surfaces, a saveLayer (`Opacity`,
a filter) around one of them, or glass on top of other glass starts a new one,
so each surface always blurs what is actually behind it.

## Ancestor transforms

Glass follows translation, scale and their animation from an ancestor
`Transform`, `FractionalTranslation` or `ScaleTransition`, such as a page that
shrinks and slides behind a modal sheet. Its shader inputs are recomputed from
the current transform each time the scene is composed, so they track every
frame even when a repaint boundary below the transform keeps the glass from
repainting.

Do not give a transform above glass a `filterQuality`. With one,
`Transform` composites through an `ImageFilter.matrix` layer: Impeller renders
the subtree, glass included, into an offscreen layer and only then scales and
moves the result. The glass's backdrop lives in that layer, whose origin
Impeller chooses from the content's bounds and clips, and `dart:ui` exposes
neither that origin nor the filter's matrix, so the optical pass cannot be
lined up with the content. That layer isolates the backdrop like the ones
listed above, and glass under it draws the same flat face, aligned with its
content, until the transform's filter goes. Debug builds print a warning the
first time this happens.

Flutter's Cupertino sheet transition uses a filtered scale for the covered
page, so the page behind `showCupertinoSheet` or a `CupertinoSheetRoute` shows
flat faces while the sheet is up; glass on the sheet itself is unaffected.
To keep glass on the covered page, use a route that scales it with a plain
transform. The showcase's `ShowcaseSheetRoute` keeps Cupertino's drag/scroll
coordination and primary transition, and uses plain transforms for covered
pages and sheets.

```dart
Transform.scale(scale: scale, alignment: Alignment.topCenter, child: page)
```

The plain transform rasterizes the scaled page directly, which is also how
Impeller samples text and images under it. In a clone of the repository,
[`research/benchmarks/transform_main.dart`](https://github.com/rehmatsg/liquid_prism/blob/main/research/benchmarks/transform_main.dart)
shows both compositions; from `research/`, run
`flutter run -t benchmarks/transform_main.dart` with
`--dart-define=PRISM_TRANSFORM_MODE=filter` or `transform`, and
`PRISM_TRANSFORM_T=-1` to animate (see the [research README](https://github.com/rehmatsg/liquid_prism/blob/main/research/README.md)).

## Cost

Blur cost depends on the affected pixel area, device, overlap, and moving backdrop.
Prefer small control surfaces, bounded blur radii, and static materials during
interaction. The built-in springs update transforms and lifted bounds; they do not animate
frost blur. An idle component has no repeating ticker.

The optical shader skips reflection samples where their weight can no longer
move a channel by two 8-bit steps, and skips the highlight and press color
matrices at zero weight. Deeper than every inward band (lens, reflections,
highlights, the tab lens's underlay) a fragment is one undisplaced read plus
grading. Reflection is confined to the rim: a band at most 4 points wide (a
quarter of the short side on smaller surfaces), and nothing inside it reflects.
Both the regular rim mirror and that band average the surroundings along the
edge with nine Gaussian-weighted taps over a window of 15% of the short side
(3 to 12 points each way), alternate taps stepping across the normal. The rim
therefore reads as one continuous line whose brightness and colour drift with
what is around the glass, and a reflection ends along the kernel's ramp rather
than breaking off. Native mirrors point for point; on small controls that
showed nearby detail as broken pieces.
The tab bar's selected pill adds its own 2-point blur pass only when the housing
is clear or frosted below 3 points; a frosted housing already covers it, and the
extra pass would cost a full backdrop capture per frame for a kernel 0.6 points
wider.

Every backdrop filter costs a full-screen copy per frame on iOS, and Flutter
renders iOS surfaces in a wide-gamut format with 8 bytes per pixel by default.
An app that does not need Display P3 can halve the bandwidth of every capture
and blur by setting `FLTEnableWideGamut` to false in its `Info.plist`.
Footprint integration scales with the frost blur: a compressed footprint under
0.3σ reads one sample, under 0.7σ a ±¼ pair, and only wider footprints the
four-point rule along the footprint's major axis; its minor axis stays inside
the frost kernel. Dispersion samples the bend about every 2 pixels (7 to
20 samples, each a pair of reads across the bend), and only where the split reaches 0.2 pixels. Each gate
keeps the change imperceptible over the blurred backdrop; at zero frost the
full paths run. The flat center skips the lens direction arithmetic,
and highlights and reflections are evaluated only within their reach of the
edge. The inner ring is evaluated in the optical pass (two `erf` terms of the
contour distance), not a separate blurred stroke. Exterior shadows are drawn as rounded-rect or
rounded-superellipse primitives, so Impeller uses its analytic blur instead of
tessellating a blurred path every frame. Press, tint and material changes update
uniforms at composition without repainting the glass content.
Smooth-corner distance bisects over the 64-chord arc whose vertices are computed
once per geometry in Dart and passed as uniforms, so the search evaluates no
`pow` or trigonometry per pixel. A terminal-segment test skips the search when
its answer is already known, and pixels whose round-corner depth proves they
lie beyond every consumer of the field (the reflections, the lens band and the
coverage ramp) skip it entirely; the round-corner depth never exceeds the
smooth-corner depth by more than 0.0181 of the radius, so the bound is exact
and the projected contour is unchanged. The circular corner sector compares
against a precomputed cosine. Terms that depend only on the surface (lens band,
displacement, dispersion split and thresholds, frost thresholds, reflection
ends, the smooth bypass depth) are computed once per surface in Dart and passed
as uniforms rather than evaluated per fragment. Geometry and edge sampling stay
at display resolution.

Frost runs as its own backdrop pass clipped to the glass contour, followed by a
shader-only optical pass. Impeller renders the input of a composed shader filter
without a coverage limit, so a blur composed under the optical shader would
filter the whole captured backdrop for every surface on every frame; on an
iPhone 16 Pro that doubled whole-device power and reached the serious thermal
state. Reflection taps outside the contour read the unfrosted backdrop, and the
rim reflection averages four taps one sigma apart in its place. Press scaling is
applied by the glass to its contour, clip, shadow and content rather than as an
ancestor transform, since a non-identity basis above a shader filter makes
Impeller re-rasterize its backdrop. Avoid wrapping glass in your own scale or
rotation transforms for the same reason. Batched group members still compose
frost into their one batch filter.

Filter descriptions are reused while their shader, uniforms and blur stay equal.
The backdrop itself remains live: movement, scrolling, material changes and
presses update the filter inputs during scene composition. Reusing a description
does not eliminate the GPU work needed to filter a changing background.

`PrismGroup` can share a shader pass among compatible regular circular-corner shapes and
circles:

```dart
PrismGroup(child: myControls)
```

Grouping preserves semantics. It shares captures and shader passes, and merges
nearby members within `PrismGroup.spacing` (8 points by default; zero
disables merging).
Members must share a background painted outside the group; keep intervening
content outside the group as well.
Incompatible, overlapping, transformed, or smooth-rectangle surfaces can use
individual passes.
Members that are not batched, and whose sampling never reaches another member's
paint, share backdrop captures while keeping their own filters. The first such
member to reach the scene paints every shared member's exterior shadow and frost
pass, each frost still clipped to its own contour, and the shared members' optical
passes then read one capture that already holds all of that frost. A group of
controls therefore costs a few backdrop captures in total instead of some per
member. Each capture ends the render pass and copies the whole screen on a
tile-based GPU, so this removes most of the pass breaks without resampling any
output.

A `PrismUnion` collapses its members into one merge-cluster member over their
bounding box, rendered by the same pass as liquid merging. It costs one
backdrop capture and one optical pass over that whole box, gaps included,
whatever the number of members; a cluster holds at most eight such shapes.

`PrismScaffold` hosts a group around its floating chrome (leading control,
actions and tab bar) automatically; the body paints first and is not a member.
Wrap your own app-bar chrome, such as toolbar groups painted over a page, in a
`PrismGroup` to get the same sharing. Plain clips between a member and
its group (a scroll view's viewport, an app bar's toolbar clip) do not keep it
out: the hoisted shadow and frost are clipped the same way. A saveLayer clip,
an `Opacity` below 1 or a filter does.

### Shared captures and edge effects

A `PrismScrollEdge`, `PrismScrollEdge.fade` or `PrismEdgeBlur`
inside a group paints its own passes in place, and glass painted after it sits
on top: the members' captures include the blurred, faded content, which their
optical passes refract, as SwiftUI glass does over a scroll edge effect. The
effect costs its own two backdrop captures beside the group's.

Paint the effect before the group's glass, as a bar's background comes before
its controls.
Outside a group, or under an isolating ancestor, an effect takes two backdrop
passes of its own and glass painted after it refracts the finished blur.

The optional batch shader targets Impeller. Builds and headless tests may print
an SkSL compatibility warning for that shader; the Skia backend uses the frosted
fallback instead of loading it.

`PrismThemeData(renderMode: PrismRenderMode.frosted)` selects the frosted
fallback on renderers that support the optical shader too. It trades the
optical pass's arithmetic for one plain blur per surface, without group
sharing; `reduceTransparency: true` removes the backdrop pass altogether. See
[customization](customization.md#rendering-mode).

Profile a release/profile build on your target phones with realistic moving
content. Simulator frame timings do not establish battery consumption or heat.
The example and regression tests are not a physical-device energy certification.

## Color and appearance

Light regular glass can draw a rim brighter than page white on supported iOS
HDR displays. The package enables EDR on Flutter's existing extended-range
surface and adapts to available headroom. SDR displays retain the SDR path.
To disable HDR rim lighting for the engine, call
`await Prism.initialize(enableHDR: false)` after initializing Flutter bindings.
Later calls without the option preserve that choice. See
[HDR measurements and limits](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_hdr_rim.md).

Regular and clear glass use vertical key/fill highlights and a thin dark
exterior rim, calibrated against iOS 27 references; regular glass uses the
highlight matrix iOS 27.2 shows for it. Both follow the existing contour.
Explicit custom optics retain their diagonal lighting. This adds arithmetic to the
optical pass without adding texture samples or a separate rendering pass.

The built-in regular surface, button and tab-bar face recipes use the extracted
iOS 27 black/white levels, saturation and fill alpha. Clear glass uses its own
extracted face values. Named material tints use full RGB matrices, and the tab
pill uses the decoded native color matrix with normalized offsets converted to
Flutter units. [Native color provenance](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_colors.md) records the source and
scope. Selected tabs retain their separately calibrated resting foreground;
regular glass buttons use the label color, explicit foreground overrides remain
literal, and prominent buttons default to white.

With Reduce Transparency on, glass paints no backdrop or optical pass at all:
each surface is its measured opaque fill, its exterior shadow and a hairline
rim drawn on the canvas, selection pills and the sidebar are opaque fills, and
edge blurs keep only their fades. Opaque chrome is therefore also the cheapest
way to render it. Native values and the differences that remain are in
[native accessibility display](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_accessibility_display.md).

The shader does not reproduce Apple's complete compositor, backdrop-dependent
appearance switching, or system blur preference. `materialBrightness` can select
a body/pill appearance independently of the source palette. Custom optics bypass
the built-in face recipe. Use theme or widget `blur`, `optics`, and color overrides
for app-owned appearance.
