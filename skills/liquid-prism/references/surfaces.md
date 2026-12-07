# Surfaces, shapes and groups

## PrismSurface

`PrismSurface` is a piece of glass around a child. It is not a control: it has
no tap action or semantics. For anything the user activates, use
`PrismButton` or `PrismToolbarItem` instead of a surface with a gesture.

```dart
const PrismSurface(
  glass: PrismGlass.clear,
  shape: PrismShape.rect(cornerRadius: 28),
  child: Padding(
    padding: EdgeInsets.all(24),
    child: Text('Hello, glass.'),
  ),
)
```

Parameters: `glass` (`PrismGlass.regular` by default, `clear`, `identity`,
each with `.tint(color)` and `.interactive()`), `shape`, `blur` (frost sigma in
logical pixels), `optics` (a full `PrismOptics` packet from `primitives.dart`),
`shadow` (false drops the material shadows, keeps the rim) and `renderMode`.
Unset values come from `PrismThemeData`.

Glass shows what is painted behind it in the same scene. Over a flat colour it
refracts little; that is expected, not a rendering fault. Glass inside glass
works (bars hold glass buttons), but each layer adds a backdrop pass.

`PrismOptics` replaces the native material recipe completely: the surface stops
following the device Liquid Glass setting and its native face grading. Reach
for it only when the design needs a specific optical look, and prefer
`glass`, `blur` and theme `refraction` first.

## Shapes

| Shape | Use |
| --- | --- |
| `PrismShape.rect(cornerRadius: r)` | Continuous (squircle) corners, the iOS default |
| `PrismShape.roundedRect(cornerRadius: r)` | Circular-arc corners |
| `PrismShape.capsule`, `PrismShape.circle` | Pills and round buttons; a circle is inscribed in its box |
| `PrismShape.uneven(topLeading:, topTrailing:, bottomLeading:, bottomTrailing:)` | A radius per corner; leading and trailing follow text direction; `smooth: false` for arcs |
| `PrismShape.ellipse` | Fills its bounds |
| `PrismShape.custom(border)` | Any `ShapeBorder` outline; optics follow up to 128 points of it, content clips to the exact path |
| `PrismShape.concentric(minimum:)` | Corners derived from the enclosing glass |

Only `rect`, `roundedRect`, `capsule` and `circle` liquid-merge with
neighbours in a `PrismGroup`. The other shapes still share the group's
backdrop.

### Nested glass: concentric corners

Do not hand-tune inner radii. `PrismShape.concentric` takes each corner from
the container's corner radius minus the gap to it, never below `minimum`.
Every glass surface publishes its own shape as the container for glass inside
it, so bars, toolbars and cards need no setup. For a container that is not
glass, such as a painted card, wrap it in `PrismContainerShape`.

```dart
PrismSurface(
  shape: const PrismShape.rect(cornerRadius: 32),
  child: Padding(
    padding: const EdgeInsets.all(8),
    child: PrismButton(
      label: 'Play',
      style: const PrismButtonStyle(shape: PrismShape.concentric(minimum: 8)),
      onPressed: play,
    ),
  ),
)
```

```dart
PrismContainerShape(
  shape: const PrismShape.rect(cornerRadius: 24),
  child: DecoratedBox(
    decoration: BoxDecoration(
      color: PrismColors.of(context).systemBackground,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(padding: const EdgeInsets.all(12), child: actions),
  ),
)
```

With no container the concentric shape uses its `fallback`, else a continuous
rectangle of the `minimum` radius. The display's corners are not a container.

## PrismGroup

`PrismGroup` lets nearby glass share backdrop captures (fewer GPU passes) and
flow into one shape as surfaces come within `spacing` points (default 8; 0
turns merging off).

```dart
PrismGroup(
  spacing: 40,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [heartButton, const SizedBox(width: 12), starButton],
  ),
)
```

- Members must share a background painted outside the group. Content painted
  between two members starts a new capture.
- `PrismScaffold` and `PrismSliverAppBar` already group their chrome. Wrap
  your own floating bar or control cluster in a `PrismGroup`.
- An `Opacity`, filter or saveLayer clip between a member and its group takes
  the member out of it.
- To draw separate glass as one shape whatever the gap between them (SwiftUI's
  `glassEffectUnion`), wrap each in `PrismUnion(id: ...)` inside one
  `PrismGroup`. The union spans the members' bounding box with the first
  member's material and shape. It needs the group and one-radius regular or
  clear glass.

## Enter and exit

Show and hide glass with `PrismVisibility`, never with `Opacity`,
`AnimatedOpacity` or `FadeTransition` (they cut the glass off its backdrop, so
it draws as a flat tinted shape until they finish).

```dart
PrismVisibility(
  visible: isEditing,
  child: PrismButton(label: 'Done', onPressed: save),
)
```

- The default `PrismTransition.materialize` fades the glass in from 1.2 times
  its size as the lens, frost and shadow grow; the child stays mounted through
  its exit and ignores input while hidden. Reduce Motion uses a short fade.
- `PrismTransition.matchedGeometry` grows new glass out of the nearest glass in
  the same `PrismGroup` and flows back into it on exit. Without a group or a
  neighbour it materializes instead.
- `PrismTransition.identity` switches instantly.
- `PrismVisibility.driven(progress: animation, child: ...)` follows an
  animation you own, such as a scroll or drag position.
- `PrismTransitionStyle` (`style:` or theme `transition`) tunes springs and
  scales; `onEnd` fires when an enter or exit settles.

```dart
PrismGroup(
  spacing: 20,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      PrismButton.icon(
        icon: const Icon(CupertinoIcons.pencil),
        label: 'Draw',
        onPressed: draw,
      ),
      PrismVisibility(
        visible: isEditing,
        transition: PrismTransition.matchedGeometry,
        child: PrismButton.icon(
          icon: const Icon(CupertinoIcons.trash),
          label: 'Erase',
          onPressed: erase,
        ),
      ),
    ],
  ),
)
```

## Layout around glass

- Lifted lenses (switch thumb, slider knob, tab and segment pills) and press
  stretch paint beyond the control's resting box. Do not clip their ancestors
  tightly, and leave a few points of room around controls.
- Do not wrap glass in your own scale or rotation `Transform` to animate it.
  Press scaling and `PrismVisibility` already move glass without a layer.
  Plain translation and scale from page transitions are fine;
  `filterQuality` on such a transform is not.
