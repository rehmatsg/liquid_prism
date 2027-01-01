# Rendering implementation guide

For the optical code, start at `shadeGlass()` in `shaders/glass_core.glsl`:
it maps coordinates and displacement, then calls `sampleGlass`, `gradeInput`,
`reflectGlass`, `gradeFace`, `lightGlass`, `gradePressed` and `hdrRim` in paint order.
`glass.frag` declares the scalar packet; `glass_batch.frag` unpacks a member
before entering the same routine. Dart packet assembly is in `RenderPrismSurface`.
`writeUniforms` writes every slot in place into a buffer its layer keeps
(`PrismFilterCache.packet`, a `PrismUniformPacket`); batches and merges pack
each member from a reused scratch packet. A composite of unchanged glass
allocates no packet: the packet sends the shader only the slots whose bits
changed and the filter is rebuilt only then. `uniforms()` returns a fresh copy
for tests, so nothing keeps a reference to a buffer that is rewritten next
frame. `test/rendering/uniform_packet_test.dart` pins the values.

For grouping, `PrismGroupData.prepare` selects shared and batched members.
`_PrismGroupGeometry.measure` computes each member's bounds and sampling reach;
`_prepareBatches` packs the accepted members. `_hoist` paints only shared
shadows and frost. Edge effects compose independently in `lib/src/rendering/edge_blur.dart`.

Read [consumer rendering requirements](../rendering.md) and the relevant native
spec before changing paint order or shaders.

## Shader ABI

`PrismRole.shaderId` values in `lib/src/rendering/recipe.dart` are explicit values shared with shader logic.
Deleted components leave holes; never renumber by enum index. The unminified
shared control lens is ID 10; the slider's native unminified lens remains ID 9.

Dart float writes and GLSL uniforms must agree in count, order and coordinate
units. The tab foreground packet appends its effect vector after the existing
65-point continuous contour array. Update both `lib/src/rendering/tab_content_lens.dart` and
`shaders/tab_content.frag` when changing this packet. Inspect all material roles
and batch paths, not only the one fixture under test.

Packets keep their float indices, but every write reaches the shader by name.
`PrismUniformLayout` (`lib/src/rendering/shader_uniforms.dart`) lists each
shader's float uniforms in declaration order, and `PrismUniforms` maps a packed
index to its uniform and the float offset within it (an array counts the floats
of all its elements), resolving each slot on its first write and reusing it
after. Change a shader's layout entry with its declarations;
`test/rendering/shader_uniforms_test.dart` checks every layout against the GLSL
and against the index the engine reads for each named float.

A running app may retain a compiled program with an old uniform count. Full stop
and rebuild is mandatory after packet/asset edits. A hot-reload RangeError or
"No uniform named" error can be a stale shader, but verify the packet and the
layout before assuming that explanation.

## Shape contour

`u_state.y` (float 43) is the contour code from `contourCode` in
`lib/src/rendering/contour.dart`, and the 276-float block of `u_shapeA`–`u_shapeD`
and `u_curve` (floats 46–321) holds that contour's data, written by
`contourUniforms`. Codes 0 and 1 are the one-radius shapes and keep their
original packets exactly (`test/rendering/shape_uniforms_test.dart` pins their
digests): 0 is the circular rounded box from `u_derived[2].w`, 1 the continuous
corner from the precomputed octant table. Codes 2 to 5 are dispatched by
`contourField` in `shaders/contour.glsl`:

- 2, circular per-corner radii: `u_shapeB` holds top-left, top-right,
  bottom-right and bottom-left, already scaled so each side holds its two
  corners. The field is the largest of the sharp box and each rounded corner.
- 3, continuous per-corner radii: `u_shapeB` as for 2, and `u_curve[0..15]` four
  quadrants in Impeller's split (`RoundSuperellipseParam::MakeBoundsRadii`):
  centre and half size, top and right octant circles with their span cosines,
  degrees and the quadrant's sign. The octants are solved in the shader
  (`superellipseCurve`) instead of read from a table, so the clip path and the
  optics are one contour. Interior points deeper than `u_derived[3].w` take the
  circular depth, as code 1 does.
- 4, ellipse: no data; the closest point comes from four steps of an evolute
  (osculating circle) iteration.
- 5, custom path: `u_curve[0].x` is the point count and `.y` 1 for even-odd
  fill; points follow from `u_curve[1]`, two per vec4, at most
  `contourMaxPoints` (128). Contours are simplified (Ramer–Douglas–Peucker, the
  tolerance grows until they fit), closed, separated by a point at 1e9, and
  oriented with the inside on each edge's left so a boundary pixel takes its
  edge's outward normal. The shader loops over every edge per pixel, so a
  custom surface costs about 128 segment tests per pixel more than a rounded
  one.

Batches (`glass_batch.frag`) and merge clusters (`glass_merge.frag`) carry no
contour block, so only code 0 batches and only the one-radius kinds merge;
other kinds stay standalone members that still share the group's captures.
The tab foreground lens (`tab_content.frag`) reads only a uniform radius, so a
per-corner or custom `selectionShape` refracts its glyphs within the largest
corner's uniform contour. `PrismShape.resolve` places leading and trailing
corners for the text direction and turns equal corners into the uniform shape,
so a resolved uneven shape with four equal radii is code 0 or 1.

## Unions

`PrismUnion` puts an id in `PrismUnionScope`; `RawPrismSurface` hands it to its
render object (`RenderPrismSurface.union`) and clears the scope for its own
content, so only the outermost glass joins. `PrismGroupData.unionsOf` turns the
mergeable members (`_mergeable`: regular or clear, a one-radius contour, not a
tab bar, clips known) that share an id, a pixel ratio and clip bounds into one
`PrismMergePiece`: the first member's surface, shape (a circle becomes a
circular capsule) and packet, drawn over the box around every member in that
member's frame without its stretch, so a pressed member grows the box but the
first member's press does not move it. The first member is the first in tree
order (`_treeOrder`), not in `members`, which keeps attach order, so glass
inserted at the front of a row leads the union. `RenderPrismSurface.writeUniforms`
takes the box as `extent`, so lens strength, face and fill follow the union's
size, as does the base blur (`PrismMergePiece.blurPass`), and the merge
cluster packs it like any member: each piece writes its
packet into the group's scratch buffer just before `writeMergeMemberUniforms`
copies it into the cluster's packet, so no piece holds the buffer between
members. `_prepareMergeClusters` then runs
the existing proximity merge over pieces instead of surfaces, and a union with
no neighbour is a one-piece cluster. Union members are all `merged`, so they
skip their own optical, frost and shadow layers; the cluster's silhouette,
shadow and frost use the pieces' contours. Unions form whatever the group's
`spacing` and `mergeRoles`, which only decide whether they also merge with
neighbours. A cluster holds at most `mergeMaxMembers` (8) pieces; further
pieces form the next cluster, or draw alone when one plain surface is left.

## Concentric shapes

`PrismShape.concentric` is resolved where it is drawn, at paint, never at
build. `RawPrismSurface` wraps its output in `PrismContainerBox` with its own
`PrismContainer`, which records the surface's box, its declared shape and the
container around it (`PrismContainer.maybeOf`). The surface then binds a
concentric shape to that container (`PrismShape.bind`), so every consumer
inside it (`RenderPrismSurface`, `PrismShapeClip`, the exterior shadow, the
fallback face `PrismFace` and the opaque rim) asks the same container for
`live` geometry and draws one contour. `PrismContainer.contour` resolves
recursively against the outer containers' contours, so nested concentric
glass needs no paint order. `RenderPrismSurface` caches the resolved shape at
the start of `paint` (`shape` returns it), and its packet takes the corner
radius from that shape rather than from the optics, which the build fills
with the declared radius. A resolved shape with four equal radii is a
one-radius shape, so concentric members keep batching and merging.
`PrismShapeClip` resolves an unbound concentric shape against the nearest
container with its own box. A container whose shape or outer container
changes repaints what resolves against it, even behind a repaint boundary:
each concentric `RenderPrismShapeClip` and each container box with a
concentric shape registers with its container while attached
(`PrismContainer._dependants`), and a container box passes the change on to
its own dependants. Glass bound to its own container sits under that
container's box with no boundary between, so it repaints with it. A surface
that moves relative to its container without repainting keeps its last radii
until it repaints.

## Tab foreground pass

The housing lens captures backdrop/bar before icons and labels. Its broad sampling
warp minifies the underlay. The glyph pass instead refracts transparent, tinted
foreground with its own SDF displacement and depth.

`ContentLensWindow.selection` stacks two `_RenderSelectionWindow`s: the
interactive, unselected row painted outside the pill path, and a display-only
selected copy (selected icons, semibold labels, selected color; no hit testing,
semantics or focus) painted inside it through an `ImageFilterLayer`. Native keeps
the same two copies, so a tab seen through the moving pill shows its selected
icon. Keep the base row the Stack's first child so opening the window never
rebuilds tab state, and keep the filter layer owned by the custom render object.
Adding an ImageFiltered widget/repaint boundary can steal the first paint,
causing content to disappear.

The transparent source rect establishes full input bounds. Intersecting those
bounds with the pill path determines the actual filter crop. Correct shader origin
for that crop. Account for DPR and ancestor transforms when converting to raster
coordinates. The lens reads that scale from `compositedTransform` while the
scene is composed (`_ContentLensLayer`), not from `getTransformTo` at paint: an
ancestor transform can animate without repainting the tab bar, and an ancestor
`ImageFilter.matrix` scales the raster only after the filter runs. Out-of-bounds
sampling returns transparent; do not clamp transparent glyph edges into streaks.

Backdrop glass cannot use that remedy: its input is the enclosing pass, whose
origin Impeller chooses. Under an ancestor matrix filter it can only warn (debug
builds, `transformedAfterRaster`). Consumer guidance is in
[rendering](../rendering.md#ancestor-transforms).

Custom tab icons should still avoid their own repaint boundaries: the refracted
selected copy has not been verified with them on a GPU. Preserve the base row's
state identity during style or selection changes. Test first render, movement and
resize, not only a settled pill.

## Face block and frost passes

`u_face` occupies floats 338–341, followed by `u_frost` at 342–345 and linear
`u_headroom` at 346 (`glassUniformCount` 347):
x is regular glass's face-fill alpha, y the inner ring shadow's opacity
(`NativeGlassShadow.ringOpacity` × shadow strength, zero for custom optics and
lenses), z the SDR luma limit and w the fill gray. The last two fields are used
by dark regular grading; clear glass and lenses bypass that grading. The batch
shader carries it as
each lens's seventeenth vec4 (`batchLensStride` 68 floats), so a batch holds
at most `batchMaxLenses` 15 lenses in its 256 vec4. `test/core/glass_tint_test.dart`
parses both shaders against these constants.

The batch packet has one shared headroom float after `u_count`; per-lens
stride/capacity stay unchanged. `lib/src/rendering/prism_display.dart` listens to the iOS
`liquid_prism/display` stream. The native display observer requests EDR only for
the engine's existing nonlinear extended-sRGB BGRA10_XR surface and restores
the host's earlier request when the subscription ends. A headroom transition
repaints surface shadows and invalidates both grouped shadow caches.
See [HDR evidence and fitted lighting](../../research/specs/native_hdr_rim.md).

The ring is evaluated in `ringShadow()` under the key/fill highlight. Its band
mask (`facing`, `gain`) is a fit documented in [native shadows](../../research/specs/native_shadows.md#the-rim-over-white-on-ios-272).

A surface's frost is a list of `FrostPass`es (`lib/src/rendering/recipe.dart`), resolved
from the tint amount for the material's own frost and plain otherwise. Passes
are of two kinds:

- A blur that replaces the backdrop (`RenderPrismSurface.blurPass`): explicit blur,
  clear glass's base, and regular's size-dependent base (`depthFade`, nothing
  up to 64 points, then one blur at `_baseTaper` of the deep radius). It is one
  `BackdropFilterLayer` under the `PrismFrostLayer`, clipped to the contour.
- Blur fills (`FrostPass.fill`): regular's fill at the captured directional
  (`lighten`/`darken`) and normal opacities, and clear glass's fill. These have
  no backdrop layer of their own. The optical pass blends them itself
  (`fillGlass` in `glass_core.glsl`) from `u_frost`, and dark regular glass
  takes its bleed from the same fill, read at four points
  `NativeGlassDepth.bleedRadius` apart to stand in for the wider native blur
  (`bleedGlass`).

The fill reaches the optical pass through the framebuffer's alpha.
`shaders/frost_fill.frag` over a blur is one `ImageFilter` instance per sigma
(`PrismShaderCache.fillFilter`), drawn with `BlendMode.modulate`: its colour is
white, so the sharp backdrop is untouched, and its alpha holds the blur in
columns of marker, red, green, blue. `readFill` rebuilds the colour from four
neighbouring pixels a few pixels inside the contour, displaced with the
backdrop so a lens refracts the fill too, and falls back to no fill when it
finds no marker (a transparent backdrop inside a saveLayer). `completeFill`
writes opaque pixels wherever the fill was stored, so no stored alpha
survives the optical pass. A merge stores one fill across its whole
bounds when any piece has one, so `glass_merge.frag` also completes the pixels
whose nearest piece has none, such as clear glass.

Two engine behaviours make this cheap (`impeller/display_list/canvas.cc`,
`SaveLayer`): backdrop layers on one `BackdropKey` share one capture, and when
every filter on the key is equal the filter is rendered once per frame over
the whole capture, each layer then being a plain textured draw in the current
pass with the layer's blend mode. That path needs at least two layers on the
key, so every fill is drawn as two halves (`PrismFrostLayer.addFill`, added at composition so no retained clip keeps a
stale key). Only
pipeline blend modes work there; `lighten`/`darken` do not, which is why the
blend lives in the shader. Fills fade in by opacity (`FrostPass.scaled`): a
per-surface sigma would make the filters unequal.

`PrismFillShare` picks the key at composition, in paint order, and keeps the
last surface's layer only until the frame ends (a post-frame callback drops
it), so the first surface of each frame starts a new key. A surface joins
the previous surface's key only if nothing but glass was added to the scene
between them, neither sits inside a saveLayer the other is outside of, their
fills have one sigma and the same linear transform to device pixels, and it
does not overlap glass painted since the key's capture. Impeller blurs the
capture using the first layer's transform. Translation preserves the blur,
but a shrinking neighbour can sharpen every surface sharing its key.
Perspective transforms use separate captures. Hoisted members use their
host's transform. Free-standing rows of controls therefore share one
capture and one blur without a `PrismGroup`. The test compares the
surfaces' own rectangles, not the blur's reach, so a later surface's fill does
not hold its neighbours' shadows or faces; under a 16-point blur that is not
visible. Each key costs a capture and a blur of the whole pass (the engine
gives the shared render no coverage hint), so many surfaces separated by
painted content cost more than adjacent ones.

In the [Impeller comparison](../../research/specs/frost_scale_comparison.png),
the circle paints first. The left column shares by sigma alone. The right
column also checks the transform. The stripes through the fixed capsule
should keep the same contrast across all three rows on the right.

`style.frost` handed to the optical pass is `FrostPass.effectiveSigma`: zero
while sharp detail shows through. A batch composes one plain frost, so only
members whose frost is a single covering pass batch; the rest share captures.
`mirrorSurroundings` in `glass_core.glsl` mixes the backdrop from the native
backdrop margin (a quarter of the shortest side, at least 16 points) into the outermost point of a regular
face. Sigmas carry `FrostPass.engineSigmaScale` because Impeller's blur is a
Gaussian cut off at sqrt(3) sigma. The calibration and limits are in
[native defaults](../../research/specs/native_defaults.md).

## Shared captures

Each `BackdropFilterLayer` makes Impeller end the render pass, store the full
screen and redraw it into a new pass; this pass break, not fragment arithmetic,
dominates the cost of many surfaces at once. An unbatched surface costs
one break for its optical pass, one more when it has a blur that replaces the
backdrop, and a share of its fill key's capture. In a group, members in
`PrismGroupData.shared` are hoisted: the first shared member to add itself to
the scene (`PrismSurfaceShadowLayer.addToScene`) paints every shared member's exterior
shadow picture and frost (clipped to that member's contour; blurs keyed by
`frostKey`, fills by the group's `PrismFillShare` key), and every shared optical
pass uses `sharedKey`. Members' own `PrismFrostLayer` and
`PrismSurfaceShadowLayer` skip themselves while hoisted. Transforms are taken relative
to the host (`inverse(host.getTransformTo(null)) * member.glassTransform()`),
so members under offset or plain transform layers stay aligned.

`PrismGroupHost` and `PrismGroupMembers` split the group's render layer from its
membership scope; the scaffold hosts the layer around its layout and scopes only
the chrome slots. Keep the contract: nothing paints between members that a
member samples. Headless tests exercise the fallback, so verify grouping with
the showcase drivers in `research/test_driver/`.

`_clipsToGroup` walks a member's layers up to the group layer. Offset, transform, plain container and annotated-region layers pass;
plain clip layers are collected (in root logical coordinates, via
`compositedTransform` divided by the DPR) and applied again to that member's
hoisted shadow and frost passes; anything else (a saveLayer clip,
opacity, filter, mask) keeps the member out of `shared`. Batching still
requires no intermediate layer at all.

## Edge effects

Edge effects paint their own passes in place. Glass painted after an effect
captures and refracts its blurred, faded content. Edge effects do not register
with the glass group or share its captures.

The pass uniforms are `u_pass`, `u_box`, `u_matrix`, `u_inverse`, `u_start`,
`u_end` (24 floats after the engine's texture size; the strips' fourth
components are their strength floors); keep `_uniforms` and
`shaders/edge_blur.frag` in step. The shader pairs Gaussian taps into one
bilinear read, so the backdrop sampler is bound linear through the same 1 x 1
image trick as the optical shader, and derives weights incrementally. Its ramp
is smoothstep, fitted to the native mask (research/specs/native_scroll_edge_spec.md).
The pass is ALU bound: taps are formed in uv space (the clamp is a free
saturate) and, from a 1.5-texel sigma up, the kernel ends at 2.88 sigma
(under 0.4% of its mass dropped, at most one 8-bit step); below that one pair
carries too much weight to drop, so 3 sigma stays. Taps past the box are
dropped and the kernel renormalised (Core Animation's `inputNormalizeEdges`,
measured on every native scroll edge blur): each tap of a pair counts by the
part of its texel inside the box, so the box edge never repeats its last row.

The haze (`PrismEdgeBlurStrip.haze`) is one more backdrop filter per strip after
the vertical pass: `ImageFilter.blur(sigma, tileMode: decal, bounds: strip)`,
Impeller's bounded blur, which drops samples outside the strip and divides by
the remaining weight, as native's `inputNormalizeEdges` with `marginWidth` 0
does. Its backdrop layer has one child, a
`dstIn` linear gradient (`_paintHazeWeight`) that scales the blurred strip
by its per-row weight (opacity over the plateau fraction, then linearly to
zero), so composited over the pass it blends the heavy blur in by that
weight, as native bars composite a 32-point blur at half opacity under a
linear mask. Keep the blur the top-level filter: Impeller passes a coverage
hint (the clip) only to the outermost filter, so a blur composed under a
shader or colour filter is computed over the whole captured screen every
frame. The haze is skipped in the texture frame. Under
an isolating ancestor (`isolatingAncestor` in `layer_transform.dart`, which
glass also uses for its debug report) the effect filters its child's raster through a
composed `ImageFilter` on its content layer instead, and adds no backdrop
pass.

## Dispersion and the tab pill rim

All glass, lifted lenses included, disperses one way. `u_derived[0].z` (float
324) carries `0.2 × dispersion × displacement × DPR`; times the bend profile it
is the split in raster pixels, a share of the local bend. `spectralScene`
samples evenly over `t` in ±7/6 of the split along the bend direction, `+t` least
bent, about every 2 raster pixels (7 to 20 samples). Each sample weighs into
red by `clamp(t, 0, 1)`, green by `1 - |t|` and blue by `clamp(-t, 0, 1)`, and
each channel is normalised by its weight. Sampling that densely keeps sharp
backdrop edges from showing as separate coloured copies. Each sample averages two
reads `±0.0907 × split` across the bend, a box about a third of the split wide,
which softens the bent image in proportion to the split; alternating sides per
sample instead of pairing them aliases into a zigzag. Splits under 0.2
pixels read the scene once. The merge shader packs the
same value. `ControlLens` sets the lens's dispersion from
`PrismLensStyle.dispersion` (default 1) × lift, × `rimRefraction` for the tab
pill, clamped to 3.

Recipe slot `u_state.w` (uniform 45, `PrismRecipe.lensRim`) carries the bright
glint, scaled by lift and `PrismTabBarStyle.rimRefraction`; 0 disables it with the
dispersion. The glint is neutral and weighted by the squared vertical facing of
the edge, so it lights the top and bottom of the contour and vanishes on the
sides, as native's held rail pill does. Its core lifts colour .14 of the way to
white, flat to .5 points in and then e-folding every .45 points, plus a .04 tail
e-folding every 2 points; with the rim light on the upper edge that totals about
+56 levels over black at the top, native's measured peak. On an HDR display
(`hdrLensRim`) the same glint shape also adds linear radiance above page white,
`lensHdrGlint` at its peak, scaled by `lensRim` and the display's headroom, so
the rim shows over a white page where the SDR glint has nothing to brighten. It
fades in with the face's luma from `lensHdrGlintFrom` to white, so over a dark
bar or dark content, where the SDR glint already shows, it adds nothing.

A lens keeps what it samples above page white: the part of each sample above 1,
such as the HDR rim of the bar under a held tab pill, is set aside before
`gradeInput` clamps the sample and added back after `gradePressed`, in the lens
pass and the flat-centre exit.

Selection pills (`tabLens` and `segmentLens`, told apart by `u_material.z`) also
draw the dark outer line all the way round, at least .45 of its side strength
(about 12% darkening on white, as native's end edge measures), and keep the face
clear, as native's held pill does. The slider's held lens (`sliderLens`) takes
the same outline and glint in light appearance only (`ControlLens` gives it
`lensRim` 1 × lift there), at half the outline strength, and darkens its face
evenly by 2.5% at full lift, ramping in from .5 to 10 points inside the rim, so
its white rim shows against a white page as on SwiftUI's light slider; dark
appearance keeps its own look. The flat-centre exit applies the same face. Other
lenses keep the top-only inner shade. All lens
lengths scale with the lens's thinner side over 70, so a pill in the vertical
rail scales like one in the bar; the glint never scales below .7, so it stays
visible on small lenses.

Lifted lenses other than the slider's (tab and segmented pills, the switch
thumb) cast a faint filled drop shadow (`shadowOpacity` .06, blur 5, 6 points
down) under an unclipped, inset hollow-ring shadow (`ringOpacity` .11), so the
held pill stands off a white page more than native's ring alone does. A lens
whose drop shadow is off instead draws a faint inner shadow along the top
clipped to the lens (matching `ClearGlassView.innerShadowView`). `_LensShadow`
scales both by the lens's shortest side, so a pill in the vertical rail matches
one in the bar.

Reserved `u_shapeD.w` (float 61) carries the lifted lens's underlay
displacement in points, limited like the rim to 0.55 of the lens's thinner side;
it is separate from the rim refraction in `u_derived[0].y`, as native gives the
underlay and the lens's glassBackground rim separate passes. Zero skips the
36-point field. `u_shapeD.z` and `u_derived[1].w` are unused and written as zero.

In the foreground packet, `u_effect` is vec4 at floats 286–289:
displacement and depth in scaled points, `0.2 × dispersion`, and zero. The glyph
pass samples its own bend the same way (`spectralContent`), so its split is the same
share of its displacement and vanishes where the glyph is not bent. Out-of-bounds
reads remain transparent. Each channel comes from its weighted premultiplied
readings; output alpha is their maximum, bounding every channel even at
antialiased glyph edges. `refractContent: false` disables both foreground effects.
Float 290, `u_tone`, is the grey level of the bar under the foreground (1 in
light appearance, .16 in dark): a channel whose readings miss the glyph takes it
for the coverage it lacks, as native disperses glyphs already over the bar.
Without it, those pixels paint the remaining channels at full alpha, which reads
as black smears on light bars. Float 291, `u_wrapper`, carries the outer
content-wrapper displacement. The shader evaluates the inner lens at the
depth displaced by that wrapper. Over the outermost raster pixel the
refracted result blends into the unrefracted input, whose clip edge is
antialiased; a hard switch at the contour leaves a stepped edge wherever a
glyph is displaced onto the rim.

The touch glow paints between the housing and lens. Clip it to the housing
including its flex expansion, so its inner edge cannot refract as a second rim.

## Shared lens and shadows

`ControlLens` owns clear optics and underlay minification; controls supply their
bounds and lift. It resolves each role's captured rim and the separate underlay
amount (9 points over 36 for every minifying lens, scaled by lift). The shader
reads that field at the refracted sample's depth, as native composes the two. `PrismLensStyle` merges shared defaults and local overrides.
Explicit optics replace the recipe; explicit blur wins over their frost.

Paint lens shadows externally, after capture, with an outside-contour clip. If
painted underneath, their clipped masks may refract as another transparent capsule.
Shadow blur/offset/ring width scale with actual lens height unless opted out.
Custom kernels/offsets require adequate clip extent; avoid hard-coded padding that
clips a deeply customized shadow.

## Enter and exit geometry

`PrismVisibility` publishes a `PrismPresenceGeometry` through
`PrismPresenceGeometryScope`. `RawPrismSurface` hands the geometry and the
press stretch to its render object (`RenderPrismSurface`, or
`RenderPrismStretchBox` without shaders), which multiplies them at the start
of each paint, once layout is complete, and repaints when the presence moves.
Everything that paint draws from the stretch (shadow, frost clip, glass clip,
content transform) and the glass transform the optical pass reads at
composition use that one value. The surface clears the scope for its own
content, so glass nested inside a surface is moved once, by the surface's
content transform. The content fade
is the surface's presence times `contentScale`, which keeps an inner
`PrismPresence` in the product.

That fade and its blur open a pass of their own, where a `BackdropFilter` has
no glass to read. `PrismContentPresence` therefore draws the backdrops of the
`PrismSelection` pills in its content beneath the fade, at its opacity and
inside the pills' own clips and transforms, while their labels fade and blur
with the rest (`PrismSelectionHoistLayer` in
`lib/src/rendering/surface_content.dart`). Only a pill that sits on a surface's
glass is drawn this way: `PrismSurfaceContent` marks that content, and the tab
bar and the glass segmented control clear it, because their pills rest on a
housing beside them. A `ColorFiltered`, `ShaderMask` or saveLayer clip inside
the content still cuts a pill off. `test/rendering/selection_presence_test.dart`
covers it.

A visibility composes its geometry with an enclosing visibility's (scales
multiply, drifts add), and one using `PrismTransition.identity` passes the
enclosing geometry through unchanged.

Materialize scales in place from `materializeScale` (1.2). When `visible`
changes, matched geometry decides only whether `PrismGroupData.members` holds
a neighbour: an attached surface that is not a lens, is fully present, and is
neither under the visibility itself nor under another visibility that is
hiding (so a neighbour that is leaving cannot be grown from, while a stable one
that is still settling its own stretch can). That decision, which reads
no geometry, picks the spring, the pulse and the presence rate. Which
neighbour, the one nearest the visibility's own box, and its centre are read
when the first surface under the visibility resolves its stretch, at its first
paint after the change, so a route transition that reparents the page that
frame cannot make the read throw and the choice uses the frame's own layout. A
reversal mid-flight keeps the neighbour it had. The neighbour's centre is
refreshed at each paint while the spring runs, so the glass tracks a moving
neighbour without a frame of lag, and kept if the neighbour detaches.
Glass presence runs at four times the spring so the small shape is opaque
while it is still inside the neighbour, which also means `PrismPresence.of`
under a matched visibility reads that faster value. The neighbour's swell is
not a stretch on its widget: `RenderPrismSurface.setPulse` holds a keyed scale
(summed, held within the largest single one) that the visibility drives from its own controller, clears
on release and that a detach drops. Widget tests run without shader filters, so
a `PrismSurface` never joins its group there; `test/rendering/build_time_geometry_test.dart`
builds the render widget with a loaded program to exercise neighbour selection,
and the other tests cover the geometry functions, the materialize path and
`setPulse` on a bare render object. Check neighbour
selection and the join with `research/benchmarks/glass_transition_main.dart`.
The fitted constants are in [native stretch and merge](../../research/specs/native_stretch_merge_spec.md#5-native-glass-entry-and-exit).

## Frame budget

The cheapest frame is one that is never drawn. Nothing in the package ticks
while idle; keep it that way (no repeating controllers, no listeners that
rebuild on unchanged values).

- Springs stop when their remaining motion is invisible. Pass `precision` to
  `springPrism` (from `PrismSettle.precision`: a quarter physical pixel of
  movement, half an 8-bit step of colour) and the spring ends once its energy
  bound says it can never stray further. Flutter's default tolerance waited for
  0.001 units/s and kept a unit-range spring ticking for 0.3 to 0.4 s more. Leave
  it null where a value's visible rate is unknown or very large (the slider
  position: its fill blends over 2 % of the value).
- Scrolling must not repaint the chrome. The scaffold's layout reads the scroll
  offset only while the large title can move (`_layoutOffset` is clamped past
  it), and `ScrollEdgeProgressBuilder` rebuilds an edge effect only when its
  strength changes. A relayout of the scaffold's `CustomMultiChildLayout`
  repaints its whole route boundary, re-recording every bar surface and shadow.
- A `PrismSliverAppBar` sits under a `RepaintBoundary`: the viewport
  repaints all slivers each scroll frame, and the pinned bar would otherwise be
  re-recorded with them. Glass uniforms are read at composition, so a reused
  bar layer still follows the scroll.
- A resting control thumb has no glass. `ControlLens` at lift 0 paints only
  its fill, clipped to the contour: every optic is scaled by lift and the
  opaque fill covers the lens, so the backdrop pass (a full-screen store and
  reload per thumb, every frame) bought nothing. Custom `optics`, frost, a
  `PrismVisibility.driven` ancestor or a tab glint (`rim`) keep the glass, since
  those are not neutral at rest. `test/controls/resting_thumb_test.dart` covers it.
- A disabled switch, slider or segmented control dims through `ControlDisabled`,
  a colour filter that composites its content at half opacity as one group, as
  native does. That filter is an isolating layer, so no glass may sit under
  it: any `ControlLens` inside paints its resting fill (scaled by presence)
  whatever its optics, and the glass segmented control keeps its glass track,
  selection pill and lens outside the group, dimming only its labels, as a
  native glass surface keeps its body and dims its content.
  `test/controls/disabled_backdrop_test.dart` covers it; captures are in
  `research/specs/native_control_states.md`.
- Glass at presence 0 (an inline title under its large title) pushes no optical
  or frost layers and is skipped when a group hoists frost. It keeps its render
  object, clip layer and group membership, so batches, merges and the first
  frame back above 0 are unchanged.

- Reduce Transparency resolves once, in `PrismColorResolver.of` (theme
  `reduceTransparency`, else `PrismSystemChrome.reduceTransparency`), and
  reaches glass through `PrismRecipe.opaque`. A surface with an opaque recipe
  takes the shaderless path (exterior shadow, `ShapeDecoration` fill,
  `PrismOpaqueRim`) and never builds a `RenderPrismSurface`, so it has no
  backdrop layers and no group membership. Edge strips drop blur and haze in
  their resolver; `PrismSelection`, `PrismScrollEdge` and the sidebar read the
  same resolver through `ResolvedColorsBuilder`, which rebuilds them when the
  device setting changes. `test/rendering/reduce_transparency_test.dart`
  covers it.
- `PrismRenderMode.frosted` (theme `renderMode`, else `PrismSurface.renderMode`)
  makes `RawPrismSurface` skip creating its shader and take the fallback it
  takes when shader filters are unsupported: `BackdropFilter` blur, tinted
  `ShapeDecoration` face, exterior shadow, no group membership.
  `ContentLensWindow` drops its foreground shader under a frosted theme. Null
  and `auto` change nothing that reaches the shader; an opaque recipe still
  wins. `test/rendering/render_mode_test.dart` installs the glass program
  through `PrismShaderCache.debugInstall` and compares the packets.

`test/rendering/frame_budget_test.dart` covers these contracts.

## Refresh contour

Compact and accessory-only scaffold headers use an independent circle below
chrome instead of the attached-drop shader. Layout publishes the full header
boundary, including accessories and docks, for the painter. The boundary also
records the lowest occupied header edge, so the resting circle has 24-point
clearance above and below without counting the normal body inset twice. The presentation is
latched when a pull starts (also for controller refreshes). Only the extra gap
not already supplied by scroll overscroll is translated into the body; this
holds space during refreshing and supports clamping physics without double
movement. Large/custom scrolling headings and headerless pages keep the drop.

The refresh shader handles the attached drop's smooth unions. Its 14-float
packet ends with the inward outline width and alpha; the outline fades away at
the original sensor-housing contour. Dark appearance uses a one-point white
outline at 22% opacity. Once the neck and anchor no longer affect the circle,
Canvas draws it with native antialiasing instead of sampling the shader's SDF.

Paint bounds include both smooth unions' possible expansion (`k / 6` each),
the anchor and the antialiasing margin. The tip can still be above the top edge
while the union protrudes below it; using the tip's bounds alone clips that
early bulge on devices without an island. Verify early pulls as well as attached,
detached and refreshing states. With `research/test_driver/showcase.dart` running, use
`DART_VM_SERVICE_URL=... dart test_driver/capture_refresh.dart <output-directory>`
from `research/` to capture both appearances and the reported device tint. Captures
are local evidence, not package assets.

## Fallback and lifecycle

Shader initialization is an optimization, not a requirement that removes fallback paths.
Check supported renderer APIs before installing a filter. A failed
`PrismShaderCache` load is reported once and is final for the process:
`PrismShaderCache.loadable` turns false, so surfaces and edge blurs take the
same fallback as on a renderer without shader filters and never retry. Dispose owned images,
listeners and animations, and ignore stale async completions after disposal.
Fallback still needs correct geometry, semantics, colors and controlled input.

Run native geometry tests and a fresh Impeller simulator capture after changing
rendering. Headless tests cannot validate sampling, color grading or layer order.
