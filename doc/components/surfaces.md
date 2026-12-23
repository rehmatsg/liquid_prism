# Surfaces & scroll edge effects

Glass surfaces, merging groups, unions, shapes, visibility transitions, and scroll edge blur/fade. See the [component guide index](../components.md) for imports and theme/style precedence.

## Surfaces

```dart
PrismSurface(
  glass: PrismGlass.clear.tint(PrismColors.of(context).purple.withValues(alpha: .2)),
  shape: const PrismShape.rect(cornerRadius: 28),
  blur: 3,
  child: const Padding(padding: EdgeInsets.all(24), child: Text('A new view')),
)
```

`PrismGlass.regular`, `clear`, and `identity` select a material. Fluent `.tint(null)`
removes tint; `.interactive(false)` removes the surface's own press feedback.
`PrismOptics` is the complete expert optical packet, with `copyWith` for
modifying refraction, edge width, dispersion, light, reflection, saturation and
blur. An explicit `blur` overrides its frost. `PrismShape.rect` has continuous
corners; `roundedRect` uses circular arcs. `circle` is inscribed in its bounds.
`uneven` sets a radius per corner (mirrored in right-to-left text), `ellipse`
fills its bounds and `custom` follows any `ShapeBorder`'s outline.
`concentric` follows the corners of the enclosing glass or
`PrismContainerShape`; see [customization](../customization.md).
`PrismGroup` shares backdrop captures among its members; see
[rendering](../rendering.md). `PrismScaffold` groups its own chrome.

Set `PrismSurface(shadow: false)` to suppress exterior and inset material
shadows while retaining rim lighting, or set `PrismThemeData(shadow: false)`
for a subtree. Widget values override the theme. Lifted control lens shadows
have their separate `PrismLensStyle.shadow` setting.

Set `PrismSurface(renderMode: PrismRenderMode.frosted)` to draw one surface as
a tinted backdrop blur without the optical shader, or set
`PrismThemeData(renderMode: PrismRenderMode.frosted)` for a subtree; an explicit
`PrismRenderMode.auto` on the surface keeps it optical under a frosted theme.
See [customization](../customization.md#rendering-mode) for what changes.

### Enter and exit

```dart
PrismVisibility(
  visible: isEditing,
  child: PrismButton(label: 'Done', onPressed: save),
)
```

`PrismVisibility` materializes glass in and out, like SwiftUI's
`glassEffectTransition(.materialize)`. The glass fades in where it sits,
settling from 1.2 times its size, while the lens, frost, light and shadows grow
from the live backdrop and content fades in and sharpens. The child stays
mounted through its exit, ignores pointers and leaves semantics while hidden,
and is then removed. `PrismTransition.identity` switches instantly; Reduce Motion
uses a short fade. `PrismTransitionStyle` (widget `style` or theme `transition`)
sets `enterSpring`, `exitSpring`, `contentBlur`, `materializeScale`,
`matchedScale` and `pulse`. A presence you drive yourself, below, is not scaled.

`PrismTransition.matchedGeometry` is SwiftUI's default for glass in a
`GlassEffectContainer`: new glass grows out of the shape next to it.

```dart
PrismGroup(
  spacing: 20,
  child: Row(
    children: [
      PrismButton.icon(icon: pencil, label: 'Draw', onPressed: draw),
      PrismVisibility(
        visible: isEditing,
        transition: PrismTransition.matchedGeometry,
        child: PrismButton.icon(icon: eraser, label: 'Erase', onPressed: erase),
      ),
    ],
  ),
)
```

The entering glass starts at a fifth of its size on the centre of the nearest
other glass in the same `PrismGroup` and travels to its own place on a bouncy
spring, joined to that neighbour by the group's liquid merge until `spacing`
separates them. The neighbour swells by about a quarter and settles as it lets
go. Exit runs the other way. The neighbour is chosen once, when `visible`
changes: the nearest glass by layout position that is fully present, at rest and
not a lens. While the transition runs the glass follows that neighbour if it
moves; if the neighbour is removed, the glass keeps heading for where it was.
With no such glass, outside a `PrismGroup`, or where shader filters are
unavailable, the glass materializes instead. `matchedScale` sets the starting
size and `pulse` the neighbour's peak swell; zero turns the swell off. The
neighbour's own movement is the layout's to animate. Taps follow the layout
box, not the moving glass, for the length of the transition.

`PrismUnion(id:, child:)` is SwiftUI's `glassEffectUnion(id:namespace:)`: the
outermost glass of every `PrismUnion` with the same `id` in one `PrismGroup`
draws as one shape, the first member's shape stretched over the box around all
of them, however far apart they are. Content, taps and semantics stay with each
member; only the glass is shared, so the gaps between members show glass
without taking taps. Use it for a row of buttons built in a loop, or where the
layout cannot keep members within `spacing`.

```dart
PrismGroup(
  child: Row(
    spacing: 24,
    children: [
      for (final action in formatting)
        PrismUnion(
          id: 'format',
          child: PrismButton.icon(icon: action.icon, label: action.label, onPressed: action.run),
        ),
    ],
  ),
)
```

A union takes its material, tint and shape from its first member in widget order,
works with merging off (`spacing: 0`) and merges with neighbouring glass like
one member. It needs a group and the shader renderer: outside a `PrismGroup`,
with Reduce Transparency or where shader filters are unavailable, members draw
their own glass. Members must be regular or clear glass with a one-radius
shape (`rect`, `roundedRect`, `capsule` or `circle`; circles join as a capsule)
and share their pixel ratio and clips; glass nested inside a member's content
does not join.

To drive presence yourself (a scroll, a drag), wrap the glass in
`PrismVisibility.driven(progress: animation, child: ...)`. Nested presences multiply.
Never fade glass with an ancestor `Opacity`: it cuts the lens off its backdrop.

## Scroll edge effects

iOS softens content scrolled under a bar with a progressive blur and a partial
fade, strongest at the edge and dissolving a little below the bar. The bar's
glass controls refract the blurred, faded content painted beneath them.

`PrismScaffold` draws this effect under its top bar while the body's
outermost scroll view is scrolled, fading toward its background (a
transparent one blurs only). `scrollEdge: false` turns it off and
`scrollEdgeStyle`, or the theme's `scrollEdge`, tunes it. The defaults are
measured from iOS 27's own effect ([spec](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_scroll_edge_spec.md)): a
3-point variable blur and a half-opacity fade held over the top third of the
strip and falling along a smoothstep over its last 98 points, a 32-point haze
blended in at half opacity, 50 points of reach below the bar, and a 16-point
scroll over which it arrives (the reveal is this package's; native shows it as
soon as content is beneath).

Behind a bottom toolbar or `bottomBar` the scaffold draws nothing by default,
as iOS does: glass controls soften what is behind them by themselves. A bar
whose content is not glass, such as a filled button over a line of small print,
reads better with the effect. Ask for it by naming the soft variant, on the
page or in the theme:

```dart
PrismScaffold(
  scrollEdgeStyle: const PrismScrollEdgeStyle(variant: PrismScrollEdgeVariant.soft),
  bottomBar: saveButton,
  body: form,
)
```

It has the shape of SwiftUI's `.soft` style there: the blur, fade and haze all
build up over the last 120 points of the window, reaching up to 44 points above
the bar, with no stretch held at full strength. Behind a taller bar it stays at
the foot of the window, and it rises with the keyboard. The bottom has no hard
variant. Where the theme asks for soft, `hiddenScrollEdges: {PrismEdge.bottom}`
drops it from one page, and `scrollEdge: false` turns both edges off.

`PrismScrollEdgeVariant.hard` is the effect under a bar with a background, as
SwiftUI's `.hard` style: it stops at the bar's edge with a one-pixel hairline
(10% black in light, 10% white in dark), blurs 2 points keeping a quarter of
that to the edge, and holds its fade and haze flat. Give the scaffold an `accessory` (a `PreferredSizeWidget` such as
segmented tabs) to extend the bar below its capsules; the effect and the body's
padding cover it. Together they make a bar like a native navigation bar with a
palette of tabs:

```dart
PrismScaffold(
  backgroundColor: background,
  scrollEdgeStyle: const PrismScrollEdgeStyle(variant: PrismScrollEdgeVariant.hard),
  accessory: PreferredSize(
    preferredSize: const Size.fromHeight(44),
    child: PrismSegmentedControl<int>(
      selectedValue: selectedFilter,
      onValueChanged: changeFilter,
      children: const {0: Text('All'), 1: Text('Saved')},
    ),
  ),
  body: list,
)
```

For a bar of your own, lay `PrismScrollEdge` in the bar's background,
filling the bar's box with the title and controls painted above it, and drive
`progress` from the scroll offset:

```dart
SliverLayoutBuilder(
  builder: (context, constraints) => SliverAppBar(
    pinned: true,
    backgroundColor: Colors.transparent,
    flexibleSpace: PrismScrollEdge(
      progress: PrismScrollEdge.progressFor(constraints.scrollOffset),
      color: Theme.of(context).scaffoldBackgroundColor,
    ),
    leading: PrismToolbar.group(size: PrismToolbarSize.navigation, items: [back]),
    actions: [PrismToolbar(size: PrismToolbarSize.navigation, content: content)],
  ),
)
```

Wrap the page (the `CustomScrollView`, or the body around it) in a
`PrismGroup` so compatible capsules share captures. Paint the edge effect
first; it keeps its own passes, and the capsules refract its output. See
[rendering](../rendering.md#shared-captures-and-edge-effects).

`PrismScrollEdge.fade` wraps a scroll view and springs the same blur and fade
in at each edge while content extends past it; its `PrismScrollEdgeStyle`
tunes `extent`, `endExtent`, `sigma`, `fadeColor`, `fadeOpacity` and
`plateau`:

```dart
PrismScrollEdge.fade(
  axis: Axis.horizontal,
  style: const PrismScrollEdgeStyle(extent: 48, sigma: 3),
  child: ListView(scrollDirection: Axis.horizontal, children: chips),
)
```

Both build on the primitive `PrismEdgeBlur`, which
blurs and fades up to two opposite edges of any child per pixel along
`PrismEdgeFade.curve`, a smoothstep fade:

```dart
PrismEdgeBlur(
  edges: [
    PrismEdgeBlurStrip(edge: PrismEdge.top, extent: 96, sigma: 3, plateau: .35, fadeColor: background),
  ],
  child: pinnedHeaderContent,
)
```

Each strip can also hold a `floor` of strength at its inner end, a `fadeFloor`
for a fade that stays flat, and a `haze`: a heavy blur blended in at
`hazeOpacity`, masked linearly past `hazePlateau`, the way native bars lay a
32-point blur at half opacity under their light variable blur so fine detail
softens without vanishing. Both blurs stay inside their strip: like native
blurs, they drop samples past its edges and reweight the rest, so content at
the screen edge or below the strip does not bleed in. Animate by scaling `sigma`, `fadeOpacity` and
`hazeOpacity`; an ancestor `Opacity` does not attenuate a backdrop blur. With
nothing active the widget paints straight through without a layer, so child
state survives. `PrismEdgeFade.gradient` builds the same fade as a plain
`LinearGradient` for decorations.
