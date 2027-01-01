# Customization

Import `package:liquid_prism/liquid_prism.dart`. The entry point exposes the public
widgets, styles, menus, `PrismOptics` and `PrismLensStyle`. Add
`package:liquid_prism/primitives.dart` for `PrismSelection`, `PrismPressable`
and `PrismSystemChrome`. Files under `lib/src/` are implementation details.

Call `await Prism.initialize()` after initializing Flutter bindings to load
the shaders and enable adaptive HDR rim lighting on supported iOS displays.
`await Prism.initialize(enableHDR: false)` keeps SDR rim lighting for the
engine. Subsequent calls without that option preserve the explicit choice.
See [rendering requirements](rendering.md) for platform support.

## Materials and surfaces

`PrismSurface(shadow: false)` disables exterior and inset material shadows while
retaining its optical rims and HDR lighting. Use
`PrismThemeData(shadow: false)` for a subtree; an explicit widget value
wins. Lifted control lenses use their separate `PrismLensStyle.shadow` setting.

```dart
PrismSurface(
  glass: PrismGlass.clear.interactive(),
  shape: const PrismShape.rect(cornerRadius: 24),
  child: content,
)
```

`PrismGlass.regular` is the standard material; `PrismGlass.clear` is more transparent.
Both follow the device Liquid Glass setting: regular keeps the backdrop sharp
under a blended blur fill as native does, and clear has no frost at the
clearest setting. Regular retains its own face grading, highlights and shadows. Leave bars on
regular for the standard treatment; choose clear explicitly for a different material.
`PrismGlass.identity` draws only the child. `.tint(color)` changes material color;
`.tint(null)` explicitly removes inherited material tint. `.interactive()` adds
spring touch feedback to a surface, without inventing an action. Use
`PrismButton` for touch, keyboard, and accessibility activation.

App-wide, `PrismThemeData(blur: 6, refraction: 30)` sets the frost and
the rim refraction of every surface that uses its material's optics, one field
each, keeping the rest of each native recipe. A surface's own `optics` or
`blur`, and the held lenses of switches, sliders, segments and tabs, keep
theirs.

Regular and clear glass follow iOS 27's Liquid Glass setting (Settings >
Appearance > Liquid Glass) by default: lower settings show more of the
backdrop, higher ones frost and whiten the glass, and glass updates as soon as
the setting changes. `PrismThemeData(glassTint: .5)` fixes the amount
(0–1) for an app or subtree; null follows the device, then iOS's default 0.5,
the fallback setting. It changes the material's own
frost and white face fill only: an explicit `blur` or `optics` keeps a plain
frost, and held control lenses keep their optics. Other platforms and earlier
iOS versions report no setting, so glass renders at 0.5.

Glass also follows the iOS Reduce Transparency setting (Settings >
Accessibility > Display & Text Size), as native does: with it on, glass
buttons, toolbars, the tab bar and fields become an opaque fill (white in
light appearance, a dark grey in dark) with a hairline rim, prominent glass
becomes its opaque tint, the selection pill an opaque grey, a navigation
scroll edge an opaque bar background with a hairline, and the sidebar opaque.
Edge blurs keep their fades and stop blurring. None of it runs a backdrop
pass. Switches, sliders and resting thumbs are unchanged.
`PrismThemeData(reduceTransparency: true)` forces it for an app or subtree and
`false` keeps glass; null follows the device, which reports it only on iOS.

### Rendering mode

`PrismThemeData(renderMode: PrismRenderMode.frosted)` draws glass in the
subtree with the frosted path that renderers without shader filters already
use, instead of the optical shader. `PrismSurface(renderMode: ...)` overrides
the theme for one surface, and a nested `PrismTheme` does it for a component;
null and `PrismRenderMode.auto` keep the optical shader wherever
`Prism.isShaderSupported`.

A frosted surface is its material's tint (or a 60% white or black face) over a
backdrop blur whose sigma is its frost's plus 4, with a faint white hairline
rim and its exterior shadow. It has no refraction, dispersion, rim lighting,
reflections, inner shadow, HDR rim or native face grading, so it reads as flat
frosted glass rather than Liquid Glass; the selected tab and segment labels no
longer refract inside the lifted pill either. Use it where the optical pass is
the bottleneck: GPUs with little fragment throughput, such as low-end Android
devices, or screens that keep glass over constantly moving content. Each
frosted surface is its own blur pass and does not share a `PrismGroup`'s
captures, so a screen with many controls can end up with more backdrop passes
than grouped optical glass; profile both on the target device. Glass with no
backdrop pass at all, for example over a platform view or for the lowest
power, is `reduceTransparency: true`, which also wins over `frosted`. Edge
effects keep their own blur in either mode.

Increase Contrast (`MediaQueryData.highContrast`) makes glass more opaque, as
the most tinted Liquid Glass setting does in light appearance and with a dark,
nearly opaque body in dark, and switches `PrismTheme.colorsOf` to the
high-contrast palette (`PrismColors(brightness, highContrast: true)`): blue,
green and the tertiary label change, the rest of the palette does not yet.
It takes precedence over `glassTint`. Override `MediaQuery` to preview it.

Shapes: `PrismShape.capsule`, `PrismShape.circle`,
`PrismShape.rect(cornerRadius: ...)` for continuous corners, and
`PrismShape.roundedRect(cornerRadius: ...)` for circular corners. A circle is
inscribed in the available rectangle without changing layout dimensions.
`PrismShape.uneven(topLeading: ..., topTrailing: ..., bottomLeading: ...,
bottomTrailing: ...)` gives each corner its own radius (continuous by default,
`smooth: false` for circular arcs); leading and trailing swap in right-to-left
text, and radii that overflow a side scale down together as `RRect` radii do.
`PrismShape.ellipse` fills its bounds. `PrismShape.custom(border)` takes the
outer path of any `ShapeBorder`, such as `StarBorder` or
`BeveledRectangleBorder`; the glass refracts and lights along that outline,
which the shader reads as up to 128 points, so very detailed outlines are
simplified (content still clips to the exact path).

```dart
PrismSurface(
  shape: const PrismShape.uneven(topLeading: 28, topTrailing: 28, bottomLeading: 8, bottomTrailing: 8),
  child: card,
)
```

Per-corner, ellipse and custom shapes share a `PrismGroup`'s backdrop capture
but do not liquid-merge with their neighbours; only `rect`, `roundedRect`,
`capsule` and `circle` merge.

`PrismShape.concentric(minimum: ...)` follows the corners of the shape around
it, as SwiftUI's `ConcentricRectangle` does: each corner takes the container
corner's radius minus its distance to that corner (the larger of the
horizontal and vertical gaps), never less than `minimum`, so a corner far from
any container corner gets the minimum. Every glass surface publishes its own
shape as the container for the glass inside it, so the bars and capsules of a
scaffold, toolbar or tab bar need nothing more; wrap other content in
`PrismContainerShape(shape: ..., child: ...)` to name a container, for example
a card painted without glass, or to override the surface around it. Corners
are continuous unless the container's are circular arcs. Radii resolve each
time the glass paints, so they follow animated layouts. Without a container
the shape is `fallback`, or a continuous rectangle with the `minimum` radius;
the display's corners are not a container yet.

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

A concentric surface that moves inside its container without repainting, such
as one in a scrolled list whose container is outside the list, keeps the radii
it last painted with until it repaints.

## Defaults and precedence

`PrismThemeData` accepts shared defaults (`brightness`, `materialBrightness`,
`tint`, `foregroundColor`, `textStyle`, `glass`, `optics`, `blur`,
`refraction`, `glassTint`, `reduceTransparency`, `renderMode`, `shadow`,
`shape`, `motion` and `haptics`) and component styles (`button`,
`switchStyle`, `slider`, `segmentedControl`, `tabBar`, `toolbar`, `search`,
`searchSuggestions`, `textField`, `form`, `toast`, `tooltip`, `colorWell`, `navigationBar`, `scaffold`,
`scrollEdge`, `transition`, the shared `lens` and `controlMotion`). The
[component guide](components.md#appearance-at-three-levels) maps each
component style to its class and the widgets it styles.

1. Local `style` fields merge over the component theme; omitted fields inherit.
2. Nested `PrismTheme`s merge non-null fields, including nested styles and lenses.
3. A `PrismThemeData` in the Material `ThemeData.extensions` fills fields the
   `PrismTheme`s leave unset.
4. Native defaults apply to fields still unspecified.

Glass, colors, selection pills and native menus share one brightness,
`PrismTheme.brightnessOf(context)`: the nearest `PrismTheme` brightness, then the
app theme's (`CupertinoThemeData.brightness`, or the `ThemeData` a `MaterialApp`
picks for its `themeMode`), then the platform brightness.

Keep visual, geometry, optical, motion and haptic overrides in the component
style. Semantic and behavioral inputs remain on widgets. The retained button
`variant`/`size` and toolbar `size` shortcuts take precedence over their style
fields; surfaces retain their direct material and optical configuration.

`PrismTheme(inherit: false, ...)` ignores ancestor `PrismTheme`s; a
`ThemeData` extension still applies underneath it. Style
`copyWith` retains a field when an argument is null; to remove an existing override,
construct a new style. Styles' `merge` combines nullable fields individually;
`TextStyle` and nested lenses merge too. Optical packets replace as a whole.
Theme `copyWith` replaces a supplied component style; theme `merge` combines it.

Explicit false and zero count as overrides. For example, local
`PrismSwitchStyle(haptics: true)` beats a component theme that disables haptics,
and `PrismSearchStyle(restingInset: 0)` beats an inherited inset.

For optics, an explicit widget `blur` wins, then its explicit `optics.frost`,
then inherited blur and optical defaults. `PrismShape` owns the contour. Shape
precedence is explicit `shape`, a 32-point rounded rectangle when the widget
has explicit `optics`, inherited `shape`, the same rounded rectangle when the
theme has `optics`, then capsule. Zero blur and `PrismGlass.identity` are
explicit choices.

Let child icons and text inherit the ambient style for consistent semantic colors.

### Material themes and theme animation

`PrismThemeData` is a `ThemeExtension`, so a Material app can keep its Prism
defaults next to the rest of its theme:

```dart
MaterialApp(
  theme: ThemeData(
    extensions: const [PrismThemeData(tint: Color(0xFF0A84FF))],
  ),
  darkTheme: ThemeData(
    brightness: Brightness.dark,
    extensions: const [PrismThemeData(tint: Color(0xFF64D2FF))],
  ),
  home: const HomePage(),
)
```

The extension always sits underneath every `PrismTheme`, whether the
`PrismTheme` wraps the `MaterialApp` or sits inside it, and each field resolves
on its own. `PrismTheme.of(context)` returns the merged result and
`PrismTheme.maybeOf(context)` returns null when neither source exists. A
`CupertinoApp` can use the extension through a `Theme` above or inside it.

When the app switches between light and dark, `MaterialApp` animates its theme
and the extension interpolates with it. Elsewhere, `PrismAnimatedTheme` animates
a change of `data` the way `PrismTheme` would apply it:

```dart
PrismAnimatedTheme(
  data: highlighted ? highlightTheme : baseTheme,
  child: content,
)
```

Numbers and colors interpolate between two set values. A field set on only one
side, such as a `tint` that falls back to the system blue on the other, switches
at the midpoint instead of fading in from zero or transparent. Durations stay
between their endpoints, and insets and sizes stay non-negative, so overshooting
curves such as `Curves.easeOutBack` remain safe.

## Reusable component styles

```dart
const softLens = PrismLensStyle(shadowOpacity: .06, ringOpacity: .03);
const appDefaults = PrismThemeData(
  lens: softLens,
  slider: PrismSliderStyle(trackHeight: 8, heldScale: 1.6),
  toolbar: PrismToolbarStyle(spacing: 2),
  search: PrismSearchStyle(showCancelButton: false),
);

PrismSlider(
  value: level,
  onChanged: changeLevel,
  style: const PrismSliderStyle(
    width: 240,
    lens: PrismLensStyle(minifyUnderlay: false),
  ),
)
```

`level` and `changeLevel` above belong to your app. Wrap controls in
`PrismTheme(data: appDefaults, child: ...)` to apply shared defaults.
The [style reference](style_reference.md) lists every field with its default.
Use [the runnable example](../example/lib/main.dart) for complete state/layout.

Every component style pairs a theme field with a local override; the
[component guide's table](components.md#appearance-at-three-levels) lists all
of them, from `button` (`PrismButtonStyle`) to `scrollEdge`
(`PrismScrollEdgeStyle`) and `transition` (`PrismTransitionStyle`).

Search typography belongs in `PrismSearchStyle.textStyle`. Style objects configure geometry, colors, contours,
material and optics. Geometry is in logical pixels; `scale` multiplies the
switch/slider/segment dimensions. Text sizing and lens minification are separate.
Parent constraints can limit preferred widths; lifted lenses paint beyond the
resting footprint. Keep room around them and avoid clipping ancestors.

Use `PrismColors.of(context)` for appearance-aware palette values. Callback,
focus/controller ownership, disabled state and input-formatting choices remain
on the widgets. The [component guide](components.md) lists these independently.

## Foreground and tint

| Setting | Effect |
| --- | --- |
| `PrismGlass.tint(color)` | Surface material tint, including alpha |
| Theme `tint` | Semantic accent; also tints prominent buttons |
| Theme `foregroundColor` | Literal color for accent-colored labels and icons |
| Button style `foregroundColor` | Literal button label color; regular glass defaults to the label color |
| Tab style `selectedColor` | Selected icon and label color |
| Tab style `unselectedColor` | Unselected icon and label color |
| Tab style `labelStyle.color` | Independent label color |
| Tab style `selectionColor` | Selection pill fill |

Theme `foregroundColor` has one meaning: wherever Prism would draw a label or
icon in the accent, it draws this literal color instead, with no calibration.
That covers the selected tab's icon and label and every sidebar icon. Fills,
tracks, cursors and glass tints (prominent buttons, switch, slider, text field
and search cursors) keep following `tint`. Regular glass buttons, toolbar icons
and segmented control labels are label-colored, not accent-colored, so
`foregroundColor` leaves them alone; color them with their own style's
`foregroundColor` (`PrismButtonStyle`, `PrismToolbarStyle`, an item's
`foregroundColor`) locally or in the theme.

Regular glass buttons draw their label in the label color, as native glass
buttons do; destructive ones use the system red. Sidebar icons use the semantic
tint directly, as native sidebars do. Selected tabs use `#0697FF` in dark
mode and `#0081F5` in light mode for the default blue tint, measured over the grouped page background. A held dark
tab uses `#27B8FF`; a held light tab uses the semantic tint. Native tab
vibrancy adapts to the backdrop; this fixed palette approximates other backgrounds.
Custom opaque tab tints use an approximate brightness adjustment; translucent
tints and explicit foreground overrides retain their literal values.
Prominent buttons default to white; disabled controls use a muted semantic color.
Explicitly colored icons, styled text, and custom artwork retain their colors.

Any of these colors, and every other color in a Prism style or theme, may be a
`CupertinoDynamicColor` such as `CupertinoColors.systemBlue`. Prism picks its
variant when the widget builds: dark or light from
`PrismTheme.brightnessOf(context)`, so a `PrismTheme(brightness:)` override
wins over the platform, high contrast from Increase Contrast, and elevated
inside a `CupertinoUserInterfaceLevel`. Text style colors, background colors
and decoration colors resolve the same way. Plain colors pass through unchanged.
The SF Symbol `palette` of a native menu icon is sent as fixed values and is
not resolved.

## Lens dispersion

`PrismLensStyle.dispersion` sets the colour split of a lifted lens at full lift,
on the same scale as `PrismOptics.dispersion`. Every lifted lens defaults to 1.
Nullable fields inherit; explicit 0 disables it. The split follows lift and the
release spring, affects the backdrop and refracted labels/icons, and is absent
at rest.

```dart
const noDispersion = PrismLensStyle(dispersion: 0);
const segmentStyle = PrismSegmentedStyle(lens: noDispersion);
const tabStyle = PrismTabBarStyle(lens: PrismLensStyle(dispersion: 1.4));
```

Shared theme lenses, component themes and local lenses merge field by field.
`refractContent: false` disables both displacement and dispersion in the
foreground. The tab's `rimRefraction` additionally scales the dispersion and
glint; setting only `dispersion: 0` keeps that glint.

## Navigation

`PrismTabBar` requires at least two tabs, a valid `selectedIndex`, bounded
horizontal space, and an `onSelected` callback. Set the callback to null to disable
activation. The parent can reject a proposed selection by retaining its index.
External selection updates interrupt the current drag. Tapping the selected tab
still invokes the callback.

`PrismTabBarStyle` exposes height, padding, icon size, label style/behavior, selected
and unselected colors, selection color and blur, bar and pill shapes, and haptics.
All fields can be supplied through the app theme and overridden per bar.
`selectionBlur` accepts 0–12 logical pixels and is independent of the enclosing
material's blur. It also applies with a custom selection color. `rimRefraction`
(0–2, default 1) scales the held pill's dispersion in the backdrop and
foreground, plus its bright glint; set it to 0 to turn all three off,
for example in a theme:

```dart
PrismTheme(
  data: const PrismThemeData(
    tabBar: PrismTabBarStyle(rimRefraction: 0),
  ),
  child: app,
)
```

Custom icons are ordinary widgets, including images and SVG widgets supplied by
your app. `selectedIcon` is optional; it is also shown for any tab seen through
the moving pill. Unchanged icon state is retained during tab, style, and
appearance updates.

RTL reverses visual positions. Arrow keys move focus and selection; Space/Enter
activates the focused tab. Hidden visual labels remain available to accessibility.

## Scroll edges and toolbars

`PrismScrollEdgeStyle` (theme field `scrollEdge`, or `style` on
`PrismScrollEdge`, `PrismScrollEdge.fade` and the scaffold's
`scrollEdgeStyle`) sets `sigma`, `falloff`, `extension`, `fadeColor`,
`fadeOpacity`, `revealExtent` and the `spring` scroll fades animate with;
`extent`, `endExtent` and `plateau` shape `PrismScrollEdge.fade` alone. A
direct `color` on a `PrismScrollEdge` wins over the style's `fadeColor`.
Fields merge individually; zero is respected (a zero `sigma` fades without
blurring).

`PrismToolbarStyle.itemTransition` and `itemTransitionStyle` govern how items
and whole groups arrive and leave; `groupSpacing` is the gap between a
`PrismToolbar`'s capsules; `spacing` sets the gap between items within a capsule.

## Motion

```dart
const motion = PrismMotion(
  travel: PrismSpring(response: Duration(milliseconds: 450)),
  press: PrismSpring(response: Duration(milliseconds: 300), bounce: 0.35),
  release: PrismSpring(response: Duration(milliseconds: 400), bounce: 0.48),
  pressScale: 1.08,
  dragProjection: 0.1,
);
```

Set `PrismMotion` in button, toolbar and tab-bar styles, or the theme's `motion`.
It controls button press/release and tab travel. Every field is optional: a
null field inherits from the component theme, then the theme's `motion`, then
the native motion, and fields merge individually, so a local
`PrismMotion(dragProjection: 0)` keeps an inherited `pressScale`. Small-control styles instead accept
`PrismControlMotion` so travel, tracking, lift, release, flex and minimum lift
can be overridden independently. See [motion and lenses](motion_and_lenses.md)
for the scope of each field and physical spring support.

The tab pill uses the native large-lens lift and release settings: a 250 ms
response with damping ratio 1, plus the extracted 220 ms hang-time parameter. The lens
grows by 8 pt on each side. The housing expands by approximately 14.14 pt in
width, with the foreground inheriting that transform. The previous inverse
housing scale was incorrect. Travel uses a 400 ms response and 0.85 damping ratio from native selection
animation calls; the exact behavior-to-property mapping remains unresolved.

Tracking, deformation, housing spring timing and glow still use fitted
approximations. Like native, the bar keeps an unselected row and a selected copy
(selected icon, semibold label, selected color) that shows through the pill, and
refracts only that copy. While held in light appearance that copy takes the
plain accent, as native does (0, 136, 255 for system blue), rather than the
darker resting calibration the committed tab uses at rest; in dark it keeps the
lighter resting calibration (native measured 48, 192, 248). It is also
magnified 1.16× about each item, native's held selected item source transform;
both follow the lift. See
[native tab bar spec](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_tab_bar_spec.md) for exact extracted values,
fixture geometry, optical passes and remaining differences.

The housing lens captures the backdrop and bar before the foreground is painted.
A broad outward sampling warp, using the captured
9 pt underlay displacement and 36 pt SDF height, makes the housing visible
through the lifted lens smaller. This is separate from its narrow rim;
the displacement profile still uses this renderer's approximation. A separate
transparent foreground filter uses the native ContentLensingView's −14 pt
displacement and 11.2 pt SDF depth to bend icons and labels near the pill's rim.
Only the selected region is filtered; the flat center retains normal content
size, and the foreground outside the pill remains unchanged. Source bounds,
density, continuous contour and movement are accounted for independently from
the housing's minification. Unsupported shader backends retain the crisp tint
window fallback.
Its rim uses the native lens highlight matrix
without the housing's face grading. The selected copy is painted
wherever the pill is, so the selected icon, weight and tint travel with the
lens. Keep custom icons free of repaint boundaries; the refracted copy has not
been verified with them.

Reduce Motion removes spring travel, overshoot, lift and scale while preserving
direct finger tracking and nonspatial feedback. There is no continuous
animation after interaction settles. Null action callbacks disable activation;
cancellation, removal, and scrolling takeover release feedback.

## Advanced shader optics

```dart
PrismSurface(
  optics: const PrismOptics(
    frost: 3,
    refraction: 18,
    dispersion: 0.12,
    edgeWidth: 12,
    reflection: 0.25,
  ),
  child: content,
)
```

Use `PrismButtonStyle.optics` and `PrismTabBarStyle.optics` for controls,
or `PrismThemeData.optics` for shared defaults.
`PrismOptics` also exposes brightness, face tint, saturation, light,
reflection reach and splay, with `copyWith` and clear/frosted/smoked presets. Constructor assertions document the accepted ranges. Explicit optical
settings replace the default material recipe.

`PrismSelection` provides just the selected fill/blur treatment for custom
controls; a button with that look is `PrismButtonVariant.inset`.
`PrismPressable` provides the lower-level semantic interaction
wrapper; its feedback-only constructor does not create an accessibility action.

## Shared feedback and navigation chrome

Theme `haptics` accepts a `PrismHaptics` callback with typed `PrismHapticEvent`
component/kind. A nested non-null hook replaces the outer hook; component false
silences it. No hook retains native feedback and platform gates. A custom hook
receives switch/slider feedback on all platforms.

Theme `navigationBar` and local `navigationBarStyle` merge field by field in
scaffold and sliver app bars. Explicit text styles on title widgets take
precedence. The SwiftUI toolbar settings map to these Dart APIs.

| SwiftUI | Liquid Prism |
| --- | --- |
| `toolbarTitleDisplayMode` | `PrismNavigationBarStyle.titleDisplayMode` |
| `toolbarTitleAlignment` | `PrismNavigationBarStyle.titleAlignment` |
| `toolbarMinimizationBehavior` | `PrismNavigationBarStyle.minimizationBehavior` |
| `toolbarMinimizationRestoration` | `PrismNavigationBarStyle.minimizationRestoration` |
| `toolbarMinimizationSafeAreaAdjustment` | `PrismNavigationBarStyle.minimizationSafeArea` |
| `toolbarVerticalBehavior` | `PrismSystemChrome.setVerticalBarBehavior` |

For an inline Duo title that comes back only near the top, use:

```dart
const PrismNavigationBarStyle(
  titleDisplayMode: PrismTitleDisplayMode.inline,
  minimizationBehavior: PrismMinimizationBehavior.onScrollDown,
  minimizationRestoration: PrismMinimizationRestoration.atScrollEdge,
)
```

A separate expanded row scrolls with the content. When the scroll passes
`revealExtent`, the large title fades over 200 ms and the compact title rises
with its own spring. Zero swaps on the first positive offset. The Duo rail's
automatic minimization keeps the same title in the control row and restores
it on reversal.

Tab/toolbar `badgeColor` and `badgeTextStyle` resolve local style > component
theme > the measured system red and white. Text-style fields merge individually.
Segmented `sizing: PrismSegmentedSizing.fitLabels` and `labelPadding` inherit
in the same order; explicit width/trackHeight/thumbHeight override fitting.
`resizeToAvoidBottomInset` is a scaffold input, default true, consuming only the
body's bottom viewInset when keyboard height is folded into padding.

[Feature evidence and contracts](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/package_features_spec.md) lists the measured
values and what remains fitted.

## Composition and placement

Use `PrismButton(label: 'Save', onPressed: save)` for a generated text label.
An optional icon combines with the label using `PrismButtonStyle.labelPlacement`
and `spacing`; `child` replaces generated content. `PrismControlSize` chooses a
native size preset, and `PrismButtonSizing.fill` fills a bounded width.
`alignment`, `minimumSize` and `maximumSize` control the content and visual bounds.
The input area remains at least 44 points when its parent allows it. The button
borrows `focusNode` and accepts `autofocus`, `onFocusChange` and `mouseCursor`.
`PrismSwitch`, `PrismSlider`, `PrismSegmentedControl`, `PrismColorWell`, a
tappable `PrismTitle` and a `PrismMenuRegion` with a `child` take the same four.
A segmented control is one focus stop whose arrow keys move the selection. A
control keeps the cursor of the region behind it unless given `mouseCursor`.

Set scaffold `toolbar` to a list of typed `PrismToolbarContent`: actions, groups, custom
widgets and spacers. Placement belongs to the content; native menu actions keep
their iOS bridge. Navigation and scaffold styles control title alignment, row
geometry, dock alignment, margins and maximum widths. See the
[1.0 migration guide](migration-1.0.md) and run `example/lib/main.dart`
for an interactive example.
