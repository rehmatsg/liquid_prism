# Component guide

Import `package:liquid_prism/liquid_prism.dart`, `package:material_ui/material_ui.dart`
and `package:cupertino_ui/cupertino_ui.dart` for the examples below.
Also import `package:liquid_prism/primitives.dart` for examples using
`PrismEdgeBlur`, `PrismEdgeBlurStrip`, `PrismEdgeFade`, `PrismSystemChrome` or
`PrismTabReselection`.
The snippets below use values and callbacks owned by your widget's State. A
runnable customization example is in `example/lib/main.dart`.

## Appearance at three levels

Keep semantic and behavioral inputs on widgets. Put visual, optical, geometry,
motion and haptic overrides in immutable `Prism*Style` objects, and use
`PrismThemeData` for shared defaults.

| Theme field | Style class | Styles | Local override |
| --- | --- | --- | --- |
| `button` | `PrismButtonStyle` | `PrismButton` | `style:` |
| `switchStyle` | `PrismSwitchStyle` | `PrismSwitch` | `style:` |
| `slider` | `PrismSliderStyle` | `PrismSlider` | `style:` |
| `segmentedControl` | `PrismSegmentedStyle` | `PrismSegmentedControl` | `style:` |
| `tabBar` | `PrismTabBarStyle` | `PrismTabBar`, including the scaffold's tab bar and sidebar | `style:` |
| `toolbar` | `PrismToolbarStyle` | `PrismToolbar`, `PrismToolbarGroup`, `PrismBackButton` and the scaffold's toolbars | `style:` |
| `search` | `PrismSearchStyle` | `PrismSearchField`, `PrismTabBarSearch` | `style:` |
| `textField` | `PrismTextFieldStyle` | `PrismTextField` | `style:` |
| `form` | `PrismFormStyle` | `PrismFormSection`, `PrismSliverFormSection`, `PrismFormRow` | `style:` |
| `tooltip` | `PrismTooltipStyle` | `PrismTooltip` | `style:` |
| `colorWell` | `PrismColorWellStyle` | `PrismColorWell` | `style:` |
| `navigationBar` | `PrismNavigationBarStyle` | Titles, layout and minimization of `PrismScaffold` and `PrismSliverAppBar` | `navigationBarStyle:` |
| `navigationBar.titleCapsule` | `PrismTitleStyle` | `PrismTitle` | `style:` |
| `scaffold` | `PrismScaffoldStyle` | `PrismScaffold` docks, background and status bar | `style:` |
| `scrollEdge` | `PrismScrollEdgeStyle` | `PrismScrollEdge`, and the scroll edges of `PrismScaffold` and `PrismSliverAppBar` | `style:`, or `scrollEdgeStyle:` on the scaffold and app bar |
| `transition` | `PrismTransitionStyle` | `PrismVisibility` | `style:` |
| `lens` | `PrismLensStyle` | Every lifted lens: switch and slider thumbs, segment and tab pills | The component style's `lens` |
| `controlMotion` | `PrismControlMotion` | `PrismSwitch`, `PrismSlider`, `PrismSegmentedControl` | The component style's `motion` |

The theme's other fields are shared defaults rather than component styles:
`brightness`, `materialBrightness`, `tint`, `foregroundColor`, `textStyle`,
`glass`, `optics`, `blur`, `refraction`, `glassTint`, `reduceTransparency`,
`renderMode`, `shadow`, `shape`, `motion` (`PrismMotion` for buttons, toolbars
and tab travel) and `haptics`.

See [all style fields and defaults](style_reference.md),
[customization](customization.md) for precedence and [motion/lenses](motion_and_lenses.md)
for the advanced controls. Search typography belongs in `PrismSearchStyle.textStyle`.

### Typography

Every Prism label and title resolves its text style in the same order: native
iOS metrics, then the app font, then `PrismThemeData.textStyle`, then the
component style's text style, then the local `style`.

- The app font is the family from `ThemeData.textTheme.bodyMedium` under a
  Material theme, or from `CupertinoThemeData.textTheme.textStyle` otherwise.
  The system San Francisco families leave the native faces untouched.
- Labels do not inherit the ambient `DefaultTextStyle`, so they render correctly
  without a `Material` ancestor.
- Sizes and weights stay native unless a theme or style sets them.

```dart
PrismTheme(
  data: const PrismThemeData(
    textStyle: TextStyle(fontFamily: 'Inter'),
    button: PrismButtonStyle(
      textStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    ),
  ),
  child: app,
)
```

On a prominent button, a local `PrismButtonStyle.tintColor` wins over the
destructive role, and the destructive role wins over a tint set in the theme.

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
`PrismContainerShape`; see [customization](customization.md).
`PrismGroup` shares backdrop captures among its members; see
[rendering](rendering.md). `PrismScaffold` groups its own chrome.

Set `PrismSurface(shadow: false)` to suppress exterior and inset material
shadows while retaining rim lighting, or set `PrismThemeData(shadow: false)`
for a subtree. Widget values override the theme. Lifted control lens shadows
have their separate `PrismLensStyle.shadow` setting.

Set `PrismSurface(renderMode: PrismRenderMode.frosted)` to draw one surface as
a tinted backdrop blur without the optical shader, or set
`PrismThemeData(renderMode: PrismRenderMode.frosted)` for a subtree; an explicit
`PrismRenderMode.auto` on the surface keeps it optical under a frosted theme.
See [customization](customization.md#rendering-mode) for what changes.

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

## Buttons

```dart
PrismButton(
  label: 'Save',
  onPressed: save,
  style: const PrismButtonStyle(
    variant: PrismButtonVariant.prominent,
    minimumSize: Size(120, 48),
    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  ),
)

PrismButton.icon(
  label: 'Favorite',
  icon: const Icon(CupertinoIcons.heart),
  onPressed: toggleFavorite,
)

PrismButton(
  label: 'Delete',
  style: const PrismButtonStyle(size: PrismControlSize.small),
  icon: const Icon(CupertinoIcons.trash),
  role: PrismButtonRole.destructive,
  autoLoading: true,
  onPressed: deleteDraft,
)
```

The icon constructor defaults to a circle and a 48-point minimum extent.
Style overrides include typography, icon size, material, optics, blur, shape,
padding, foreground and motion belong in `PrismButtonStyle`. The retained
`variant` and `size` widget shortcuts override their style fields. Regular
glass buttons default to the label color (black in light, white in dark), as
native glass buttons do; set `PrismButtonStyle.foregroundColor` for accent text.
Prominent buttons default to white text and use a neutral material tint while
disabled.
Null callbacks and `enabled: false` disable every activation path.
`isLoading`, or `autoLoading` while the future `onPressed` returns is pending,
swaps the content for an activity indicator in the same space and ignores
activation while keeping its colors, focus and enabled semantics, and announces
`PrismLocalizations.loadingButtonValue` as its value;
`PrismButtonStyle.loadingIndicator` replaces the built-in indicator. Without either, async callbacks can
overlap. `role` says what the action does, as SwiftUI's `ButtonRole` does:
`PrismButtonRole.confirm` takes the prominent look unless `variant` says
otherwise, and stands alone in a tinted capsule on a `PrismToolbarItem`;
`close` shows the system close glyph (the toolbar style's `closeIcon`, as on
`PrismBackButton(close: true)`) when no icon is given, so
`PrismButton.icon(role: PrismButtonRole.close)` needs no icon; `cancel` keeps
the regular look; `destructive` draws the system red as a regular button's
foreground and a prominent button's tint, over a component theme's foreground
(the local style's `foregroundColor` still wins). Flutter's semantics have no
role for these, so a role changes the look only, not what assistive
technologies hear. Style `tintColor` tints the glass directly. `icon`
sits beside the label at the style's `labelPlacement` and `trailingIcon`
follows both. `onLongPress` plays the theme's long-press haptic
(`PrismHapticComponent.button`) and wins over the tap once recognized.
`semanticLabel` replaces the accessible name; a button whose `child` replaces
the generated content can drop `label` and name itself with `semanticLabel`
alone. Every button keeps a 44-point
hit area, so `PrismControlSize.small` (28 points) suits text actions in a
bar's `trailing` slot.

Glass belongs to the controls layer. For buttons inside content, such as forms
and cards, use the flat variants, like SwiftUI's `.bordered`, `.borderless` and
`.plain`: `PrismButtonVariant.bordered` fills a capsule with the tertiary system
fill and draws its content in the accent, `borderless` draws accent content with
no background, and `plain` draws label-colored content with no background. They
build no glass surface and dim while held instead of stretching. Sizes, roles,
loading, disabled, menus and icon-only buttons work as they do for glass. Style
`tintColor` recolors their content, and a bordered button's fill takes the tint
at the tertiary fill's opacity; the destructive role does the same in red.

```dart
PrismButton(
  label: 'Add to list',
  variant: PrismButtonVariant.bordered,
  size: PrismControlSize.small,
  onPressed: addToList,
)
```

`PrismButton.toggle` is an on/off button, like SwiftUI's `.toggleStyle(.button)`
with `.buttonStyle(.glass)`: regular glass while `selected` is false and
prominent while it is true. A tap proposes `!selected` to `onChanged`, and
VoiceOver reports it as a toggled button rather than a selected one.

```dart
PrismButton.toggle(
  label: 'Bold',
  icon: const Icon(CupertinoIcons.bold),
  selected: bold,
  onChanged: (value) => setState(() => bold = value),
)
```

## Switches

```dart
PrismSwitch(
  label: 'Notifications',
  value: notifications,
  onChanged: (next) => setState(() => notifications = next),
  style: const PrismSwitchStyle(scale: 1.2, haptics: false),
)
```

`label` is the accessible name of a switch shown without a visible one. For a
visible label, put the switch in a `PrismFormRow` (see [Forms](#forms)).

Scale adjusts visible geometry proportionally; the hit area stays at least
44 points. For independent geometry use `width`, `trackHeight`, `inset`,
`thumbSize` and `liftedThumbSize` (before scale). Width must leave room for the
resting thumb and both insets. Track/lens contours and colors are separate.
`onChangeStart` and `onChangeEnd` optionally report interaction boundaries.

Default iOS haptics fire once on a toggle or each crossed drag boundary.
Set `PrismSwitchStyle(haptics: false)` to disable them locally. Quick taps retain
a 220 ms minimum lift.
The whole switch is its thumb: a touch claims the pointer, so a drag at any
angle toggles it, even inside a scroll view.
The default track is 63 × 28; the rest/held thumbs are 37 × 24 and 58 × 38⅓.

When Settings > Accessibility > Display & Text Size > On/Off Labels is on
(`MediaQuery.onOffSwitchLabelsOf`), the track shows the native glyphs: a white
1 × 10 bar 14.5 points from the leading edge and a 10-point grey ring 15.2
points from the trailing edge. The thumb covers the glyph on its own side.
They scale with the switch and swap sides in right-to-left layouts.

## Sliders

```dart
PrismSlider(
  label: 'Volume',
  value: volume,
  min: 0,
  max: 100,
  divisions: 20,
  semanticFormatterCallback: (value) => '${value.round()} percent volume',
  onChanged: (next) => setState(() => volume = next),
  onChangeEnd: saveVolume,
  style: const PrismSliderStyle(
    trackHeight: 8,
    thumbSize: Size(40, 24),
    heldScale: 1.6,
    lens: PrismLensStyle(shadowOpacity: .07),
  ),
)
```

Parent constraints set the final width; the preferred default is 300. The style
also offers `width`, `scale`, `hitHeight`, colors and a track contour. Narrow
constraints fit the resting thumb proportionally. Values are in your real range;
`divisions` specifies intervals. The formatter receives actual values for current,
increased and decreased semantics. `max == min` disables interaction.

A stepped slider draws no tick marks by default, as a SwiftUI
`Slider(value:in:step:)` on iOS 27 does. Set `showTicks: true` in the style or
the theme's `slider` style to draw one dot per allowed value, as
`UISlider.trackConfiguration` does: 3-point dots in the opaque separator color,
4 points below the track, from the thumb centre's first position to its last.
The thumb covers the dot under it, and the slider keeps its size and hit area.
`tickColor` overrides the color.

The iOS 26 track configuration options are constructor arguments, in the
slider's own range:

```dart
PrismSlider(
  label: 'Balance',
  value: balance,
  min: -1,
  max: 1,
  neutralValue: 0,
  enabledMin: -.8,
  enabledMax: .8,
  ticks: const [PrismSliderTick(0)],
  minimumValueLabel: const Icon(CupertinoIcons.speaker_1_fill),
  maximumValueLabel: const Icon(CupertinoIcons.speaker_3_fill),
  onChanged: (next) => setState(() => balance = next),
)
```

- `neutralValue` starts the fill there instead of at `min`, so it grows toward
  the thumb in either direction, as `UISlider.TrackConfiguration.neutralValue`
  and SwiftUI's `neutralValue:` do. The fill still blends into the track's ends
  across the first and last 2%.
- `enabledMin` and `enabledMax` limit input to part of the range, as
  `enabledRange` does: drags, taps, keys, accessibility increase and decrease
  (and their previews) and the limit haptic all stop at the enabled bounds.
  The rest of the track and its ticks stay visible at the disabled control's
  half opacity. A parent value outside the enabled range is shown as is.
- `ticks` draws a dot at each `PrismSliderTick` value, with the stepped
  slider's tick geometry, instead of one per division. Explicit ticks show
  unless the style sets `showTicks: false`. With `snapsToTicks: true`, as
  `allowsTickValuesOnly`, input only proposes the ticks inside the enabled
  range, and the arrow keys and accessibility steps go from tick to tick.
- `minimumValueLabel` and `maximumValueLabel` sit before and after the track,
  swapped in right-to-left layouts, as `minimumValueImage` and
  `maximumValueImage` do. The slider keeps its width and shortens the track,
  with `valueLabelSpacing` (12 points) on each side. Icons and text default to
  the label color. They are decorative: accessibility reads only the slider,
  and they dim with it when disabled.

The grabbed thumb follows the finger directly. The fill blends smoothly to the
endpoints across the first/last 2%. Default thumb lift is 1.55×; the track seen
through it keeps its normal thickness. Both are preserved under customization.

The held knob uses the slider's measured lens inputs: a 6.66-point rim with
11.1 points of refraction, a face black point of .1 that lifts dark backdrops
seen through it, and the contact shadow kept under the lifted knob. Tune them
with `PrismLensStyle.rimWidth`, `rimRefraction`, `rimLight`, `faceBlack` and
`heldContactShadow` in the slider's `lens`. Switches, segmented controls and the
tab pill default to their own native rims (11.5 / 6.9, 8.8 / 7.04 and
10.5 / 7 points of refraction / band).

On iOS a light impact plays when a drag, tap, key or accessibility step reaches
the minimum or maximum and the parent accepts that value. It plays once per
arrival: holding against the end is silent until the value leaves it. External
value updates, cancellation and rejected values are silent. Turn it off with
`PrismSliderStyle(haptics: false)` in the slider's `style`.

Touches within the held thumb's half width (28.7 points by default, at least 22)
grab it: the slider claims the pointer, lifts the thumb and follows a drag at
any angle by its horizontal component, so a scroll view around it never takes
that drag and a quick flick needs no hold. The rest of the track is inactive,
as on iOS: holding it lifts and moves nothing, and a mostly vertical drag from
it scrolls an enclosing list. A tap on the track still jumps the value there,
and a horizontal drag from it takes the thumb to the finger and follows.

## Segmented controls

```dart
PrismSegmentedControl<String>(
  label: 'Appearance',
  selectedValue: appearance,
  onValueChanged: (next) => setState(() => appearance = next),
  children: const {'light': Text('Light'), 'dark': Text('Dark')},
  style: const PrismSegmentedStyle(
    labelStyle: TextStyle(fontSize: 14),
    selectionInset: 3,
    liftInset: Size(10, 6),
  ),
)
```

Map insertion order determines order. Use two or more unique values and a
selected value in that map. Reordering cancels an obsolete gesture. Each child
can be any widget. Configure preferred width, geometry scale, hit/track/thumb
heights, selection inset, lift inset per side, colors and typography.
Set colors in `PrismSegmentedStyle`; local fields override the component theme. `onChangeStart`/`onChangeEnd` use your
value type. Touch commits on release; keys and semantics commit immediately.

### Glass segmented control

Use the glass variant when the control floats over scrolling content, as iOS
does for a segmented picker in a toolbar:

```dart
PrismSegmentedControl<String>(
  selectedValue: kind,
  onValueChanged: (next) => setState(() => kind = next),
  children: const {'media': Text('Media'), 'links': Text('Links'), 'docs': Text('Docs')},
  style: const PrismSegmentedStyle(variant: PrismSegmentedVariant.glass),
)
```

The track becomes a glass capsule 44 points tall, the height of a navigation
toolbar capsule, the resting selection a tinted pill inset 4 points, and labels 15-point regular in the label color for both
states. Holding the selection lifts it into the same lens the tab bar uses.
Gestures, semantics, sizing and every other style field work as in the plain
variant. Disabled, the glass track and selection keep their full glass and only
the labels dim, as native glass surfaces do; the plain variant dims as a whole.
In a 48-point bar, such as a bottom toolbar or the iPhone Duo rail, set
`trackHeight: 48` and `thumbHeight: 40`. Set `glass` to choose the track material, and set the variant in
`PrismThemeData.segmentedControl` to apply it app-wide.

A touch on the selected segment grabs the selection: it claims the pointer,
lifts, and follows a drag at any angle. A touch on another segment behaves as on
iOS: the selection neither lifts nor moves, the touched label dims to .4, a
horizontal drag moves that highlight, and release commits the segment under the
finger while the selection travels there, lifted. A mostly vertical drag from an
unselected segment scrolls an enclosing list and commits nothing.

While the selection is held, labels under its rim bend inward, as on iOS 27;
a label centred in the selection stays still. `PrismSegmentedStyle`'s
`refractContent: false` or `contentRefraction: 0` turns this off, and
`contentDepth` sets the width of the bending band.

## Tab bars

```dart
PrismTabBar(
  selectedIndex: selectedTab,
  onSelected: (next) => setState(() => selectedTab = next),
  tabs: const [
    PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
    PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
  ],
  style: const PrismTabBarStyle(labelBehavior: PrismTabLabelBehavior.selected),
)
```

The default compact housing uses the widest measured label, with an 86-point
minimum tab spacing and 32 points of label breathing room. Tune those with
`minimumTabWidth` and `labelPadding`; use `sizing: PrismTabBarSizing.fill` to fill a bounded parent.
Hidden labels still have accessibility names. `selectedIcon` accepts custom
selected artwork, shown for the selected tab and for any tab seen through the
moving pill. While the pill is held or moving, the bar builds a display-only
selected copy of every tab for the inside of the pill, so a stateful icon can
briefly have two instances. Keep custom icon widgets free of repaint boundaries.

A touch anywhere on the bar claims the pointer and moves the pill to that tab.
A drag at any angle, or a quick flick without a hold, then moves the pill along
the bar and commits the projected tab on release; an enclosing scroll view does
not take it. A cancelled pointer commits nothing.

Housing material/motion, layout, typography, colors, contours, haptics and independent resting selection
blur are customizable. `lens` customizes the lifted face; `refractContent: false`
or `contentRefraction: 0` disables glyph refraction. `contentDepth` adjusts its
rim region (native defaults 14 displacement / 11.2 depth). `rimRefraction`
(0–2, default 1) scales the held pill's dispersion, which splits its view of the
housing into colour, and the glint inside its contour that keeps the pill
visible on a dark housing; 0 turns both off. Style `motion` is
`PrismMotion` for travel, press scale and projection; native lift/flex defaults
remain calibrated separately. Safe-area positioning belongs to the parent.

### Prominent tab

```dart
PrismTab(
  label: 'Compose',
  icon: Icon(CupertinoIcons.square_pencil),
  role: PrismTabRole.prominent,
)
```

A tab with `role: PrismTabRole.prominent` leaves the housing and becomes a
separate glass circle after it, on the trailing side, as UIKit's prominent tab
does. It keeps its index in `tabs`, and `selectedIndex`, `onSelected` and
`onLongPressed` work as for any tab, so the app decides what selecting it does.
At most one tab may have each role.

- Horizontal bar: the circle is the bar's height (62 points by default) and
  sits 8 points after the housing. The circle and housing together keep the
  width the bar would have without the role; the housing shrinks by the circle
  and gap, and the other tabs re-pitch inside it. This holds for both sizings.
- Vertical bar (the iPhone Duo rail): the circle is the rail's width (48) and
  sits 12 points below the rail. The rail keeps its length, so in the scaffold
  it moves up by 60 points.
- The circle shows the icon only; the label stays its accessible name. The
  sidebar lists the tab as an ordinary row.
- The pill never travels to the circle, and a drag along the housing never
  selects it. Pressing the circle scales it like a glass button and dims its
  glyph until the finger lifts; selecting it fades the pill out where it is
  over 0.25 s, and the glyph takes the selected colour. Selecting a tab
  afterwards fades the pill in at that tab, lifted, and settles it. Reduce
  Motion skips the press scale and the fades.
- `PrismTabRole.search` is laid out as an ordinary tab while the bar is at
  rest, and moves to the trailing circle while it is minimized. In a scaffold
  with `tabBarSearch` it is the circle at rest too (see
  [Search tab](#search-tab)).

### Minimized tab bar

```dart
PrismScaffold(
  tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollDown,
  tabBar: PrismTabBar(
    tabs: tabs,
    selectedIndex: selected,
    onSelected: select,
  ),
  slivers: slivers,
)
```

`tabBarMinimizeBehavior` collapses the scaffold's bottom tab bar to its
selected tab while the page scrolls, as UIKit's `tabBarMinimizeBehavior` does
on the iPhone. The default, `never`, keeps the bar as it is.

- It minimizes after 65 points of scroll in the chosen direction within one
  drag, while the finger is still down. Shorter drags do not add up.
- It restores when the person taps the minimized tab, when the status bar
  scrolls the page to the top (as that scroll starts), and when a scroll back
  reaches the content's top edge. A scroll back that stops short of the top
  leaves it minimized. `onScrollUp` mirrors the trigger and restores at the
  bottom edge.
- The housing morphs into a 48 point circle that shows only the selected
  tab's icon (its selected icon, in the selected colour) at the bar's leading
  end, on the spring UIKit's morph uses, which passes the circle's size
  slightly before settling; the other tabs shrink into it, fading and
  blurring. The selection pill is the circle while minimized and grows back
  into the selected tab's pill. Tapping the minimized tab presses it like a
  glass button, and the bar grows back from the pressed size without a
  bounce. A prominent tab's circle shrinks to 48
  points at the trailing end. Both circles sit inside the resting bar on its
  centre line, at its ends. In a scaffold, when the bar spans its whole row
  (the window less the bar's side margins, as on the iPhone) they are inset
  by (bar height - 48) / 2, which puts them 28 points from the window's
  edges; when the bar is narrower and centred (the 400 point bar on the open
  iPhone Duo, or a compact bar with few tabs) they are flush with its ends.
  A bar outside a scaffold always takes the inset. Right-to-left layouts
  mirror them. The bar keeps its size, so the body's bottom inset does
  not change.
- A `PrismTabRole.search` tab leaves the housing and becomes the 48 point
  trailing circle while minimized, unless a prominent tab has the circle.
  Tapping a minimized trailing circle selects its tab and restores the bar.
- If the prominent tab is selected, the leading circle shows the last
  ordinary tab that was selected.
- The minimized tab is one button named by the tab's label with the value
  `PrismLocalizations.collapsedTabBarValue` ("Collapsed"). The hidden tabs
  leave the semantics tree and focus order.
- Reduce Motion switches between the states without the contraction.
- The scaffold drives only a bottom bar. The rail (the iPhone Duo's vertical
  bar), the side and top docks and the sidebar never minimize on scroll, and a
  vertical bar ignores `minimized`, as native does.

Outside a scaffold, set `PrismTabBar.minimized` yourself and restore the bar
in `onExpand`, which is called when the minimized tab is tapped. The scaffold
drives the same state for the bar you hand it.

### Search tab

```dart
PrismScaffold(
  tabBar: PrismTabBar(
    tabs: [
      ...tabs,
      PrismTab(
        label: 'Search',
        icon: Icon(CupertinoIcons.search),
        role: PrismTabRole.search,
      ),
    ],
    selectedIndex: selected,
    onSelected: select,
  ),
  tabBarSearch: PrismTabBarSearch(
    controller: query,
    placeholder: 'Search',
    onSubmitted: submit,
  ),
  body: results,
)
```

`tabBarSearch` turns the search tab into a search field above the keyboard, as
UIKit's tab view does with search tab selection activation on iOS 27. It needs
a `PrismTabRole.search` tab in a `PrismTabBar` (a debug assert checks this).

- At rest the search tab is the trailing circle, icon only, with the same
  geometry as a prominent tab: the bar's height and 8 points after the housing
  on a bottom bar, the rail's width and 12 points below the rail. It is not
  part of the pill's travel or the tab drag.
- Selection stays with the app. Tapping the circle calls `onSelected` with the
  search tab's index, and search is open exactly while that tab is selected.
  The scaffold remembers the last other tab that was selected (the first
  ordinary tab if the app starts on the search tab) and closing calls
  `onSelected` with it.
- Opening focuses the field, so the keyboard comes up. The search circle's
  glass grows into the field, its glyph travelling to the field's leading
  magnifier while the placeholder and a 48 point close button fade in. On a
  bottom bar the housing contracts, fading, to the 48 point tab circle of the
  minimized bar at the bar's leading end, in step with the field. Both follow
  one progress: the keyboard inset as a fraction of its settled height (the
  first time, the keyboard's measured curve), or that curve alone without a
  software keyboard. The field's bottom edge stays 8 points above the
  keyboard on every frame, read from `MediaQuery.viewInsets` in the same
  layout. Closing is the reverse, in step with the keyboard going down: the
  field shrinks back into the circle, fading its text and close button, and
  is the circle again on the frame the keyboard is down, while the bar grows
  back. Without a keyboard the field stays in the bar row after the tab
  circle. Risen, field,
  8 point gap and close button form one centred group as wide as the window
  less 8 point margins, at most 548.58 points: 8, 490, 330 x 48 plus the button
  at 346 on a 402 point iPhone window, and a centred 548.58 point group on the
  669 point open iPhone Duo.
- On the rail (the iPhone Duo's vertical bar) the rail stays and its pill is
  hidden while the search circle is selected, and fades back in at rest when
  search closes. The circle under the rail grows into the field the same
  way. The field and close button sit in the circle's row, the button in the
  rail's column,
  the field from the rail's distance to the window edge on the other side, and
  rise with the keyboard the same way: 24, 318, 362 x 48 and the button at 394
  on the folded Duo above a 304 point keyboard.
- The body's bottom inset is the keyboard's height while it is up, as for any
  keyboard.
- The close button, named `PrismLocalizations.cancelSearchButtonLabel`, and
  the collapsed tab circle both close search: the field loses focus, the
  keyboard goes down, and the previous tab is selected through `onSelected`.
  The field has no cancel button of its own. Text in the controller stays; the
  app owns it and can clear it in `onSelected`.
- If the keyboard goes away while the search tab stays selected, the field and
  the close button stay in the bar row (the circle's row on the rail) until
  the person taps the field again or closes search.
- Scroll minimizing is suspended while search is open. Tapping the search
  circle of a minimized bar opens search directly.
- A prominent tab always has the circle. With one, the search tab stays an
  ordinary tab and selecting it shows its page without a bottom field; give
  that page its own `PrismSearchField`.
- The top dock, the side docks and the sidebar show no bottom field: the
  search tab is an ordinary item there.
- Reduce Motion switches between the states without the travel.
- Pass a `PrismSearchController` as `controller` for tokens; `style` styles
  the field. Scopes are not offered on the bottom field.

Not supported yet: on the open iPhone Duo in landscape a code-driven selection
of the native search tab showed no bottom field and kept the field in the
navigation bar; Prism uses the folded rail behaviour in every rail posture.

### Tab bar accessory

```dart
PrismScaffold(
  tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollDown,
  tabBarAccessory: Builder(
    builder: (context) => Row(
      children: [
        const Icon(CupertinoIcons.music_note),
        Expanded(
          child: Text(
            PrismTabBarAccessoryPlacement.of(context) ==
                    PrismTabBarAccessoryPlacement.inline
                ? 'Song'
                : 'Song by Artist',
          ),
        ),
        PrismButton(
          variant: PrismButtonVariant.borderless,
          label: 'Play',
          onPressed: play,
          child: const Icon(CupertinoIcons.play_fill),
        ),
      ],
    ),
  ),
  tabBar: PrismTabBar(
    tabs: tabs,
    selectedIndex: selected,
    onSelected: select,
  ),
  slivers: slivers,
)
```

`tabBarAccessory` shows any widget in a 48 point glass capsule that belongs
to the tab bar, as UIKit's tab view bottom accessory does on iOS 27, for
content such as a mini player. The scaffold draws the capsule with the tab
bar's glass and gives the child its bounds, label-coloured icons and text.
The child reads `PrismTabBarAccessoryPlacement.of(context)` to switch layouts
(`maybeOf` is null outside an accessory).

- On a bottom bar it is `expanded`: 8 points above the bar, as wide as the
  bar with its trailing circle (21, 735, 360 x 48 on a 402 point iPhone
  window; 400 points wide on the open iPhone Duo). The body's bottom inset
  grows by 56 points.
- While the bar is minimized it is `inline`: in the bar's row between the
  minimized tab circle and the trailing circle, 14 points from each, or
  ending at the trailing circle's outer edge when there is none (90, 798,
  284 x 48 with four tabs; 222 wide with a prominent tab). The body's bottom
  inset returns to the bar's own.
- The placement and the inset change in the frame the bar starts to
  minimize or restore. The capsule moves on its own native springs, started
  in the same frame as the bar's morph: minimizing, its width first and its
  drop into the row 0.03 s later; restoring, its rise first and its width
  0.05 s later. It is drawn under the tab bar, so where the two meet during
  a restore the bar's tabs stay on top, and it never touches the circles.
- While `tabBarSearch` is open it stays `expanded`, 8 points above the bar's
  row and inset to the minimized circles' edges (28, 742, 346 x 48 on the
  iPhone), under the keyboard.
- On the rail (the iPhone Duo's vertical bar) it is always `expanded`, in the
  content column at the row of the rail's bottom circle, 50 points from the
  content's outer edge and 42 from its edge at the rail (50, 606, 290 x 48
  folded; 50, 597, 775 x 48 open in landscape), and the body's bottom inset
  is 72. While search is open it sits 56 points higher, above the field's
  starting row.
- With the tabs in the sidebar, in a top or side dock, or without a tab bar,
  it sits at the bottom of the content column with the bottom bar's margins,
  at most `PrismScaffoldStyle.tabBarMaxWidth` wide. Native does not show
  this case on the iPhone or the iPhone Duo; the layout is Prism's choice.
- It hides with the bottom bar while a software keyboard is up.
- Reduce Motion switches between the placements without the travel.

Scaffolds without `tabBarAccessory` lay out exactly as before.

## Scrolling pages

Pass `slivers:` instead of `body:` and the scaffold builds the scroll view:

```dart
PrismScaffold(
  title: const Text('Applications'),
  largeTitle: const Text('Applications'),
  toolbar: [PrismToolbarGroup(items: [filter]), PrismToolbarGroup(items: [sort, search])],
  onRefresh: reload,
  bottomBar: PrismButton(label: 'Save', onPressed: save),
  slivers: [
    SliverList.builder(
      itemCount: 30,
      itemBuilder: (context, index) => ListTile(title: Text('Item $index')),
    ),
  ],
)
```

It pads the content below the bar, large title and accessory and above the tab
bar, `bottomBar` and keyboard; follows the scroll for the edge effects and the
large title; and dismisses the keyboard on drag. `scrollController` hands the
page its controller. Pinned `SliverPersistentHeader`s pin below the bar, and
`SliverFillRemaining` fills the space between the insets, for empty and error
states. Like `SliverSafeArea`, the page removes the insets it applies from the
`MediaQuery` its slivers see, so a nested scroll view, such as a horizontal
`ListView` in a card, does not pad itself by the bars or the rail again.
`bottomBar` pins a bar above the home indicator, tab bar or keyboard; on iOS it
rests 28 points above the window's bottom edge and 10 above the keyboard, as
native bottom toolbars and search fields do. Content under it takes a bottom
scroll edge effect in the same glass group as
the top one. That edge follows the bar's laid-out height, so a bar that
collapses to nothing (a presence animation kept mounted) fades its edge out
over its last `revealExtent` points (16 by default) and draws none at zero height. Like a Material `bottomNavigationBar`, it is offered the screen's
height and must size to its content: an `Align` or a presence animation that
fills its constraints would cover the page, so wrap one in
`Column(mainAxisSize: MainAxisSize.min)`. A `body` still works for content that builds its own scrollable:
the insets arrive as `MediaQuery.padding` ([Content under
glass](#content-under-glass) covers explicit padding). When that body's lists sit one level
down, as in a tab view, pass `scrollDepth: 1`. A reversed body, such as a
chat's `ListView(reverse: true)`, is read as it appears on screen: the edge
effects, large title, hide on scroll, pull to refresh and the status-bar tap
follow the screen's top and bottom, not the list's start and end.

### Pull to refresh

`onRefresh` is the whole API, for `slivers` and for a `body`:

```dart
PrismScaffold(
  title: const Text('Inbox'),
  onRefresh: () => inbox.reload(),
  slivers: [
    SliverList.builder(
      itemCount: 30,
      itemBuilder: (context, index) => ListTile(title: Text('Message $index')),
    ),
  ],
)
```

On a window with a side rail the scaffold insets every sliver so content clears
the rail. Wrap a horizontal list in `PrismSliverEdgeToEdge.box` to let it rest
inside that inset but scroll under the rail; it keeps the side insets in its
`MediaQuery.padding`, so a horizontal `ListView` without its own padding rests
inside them, and you can read `MediaQuery.paddingOf` for them when you add your
own page margin. Plain slivers see no padding.


With a compact title or accessory-only header, pulling scales and fades a circle
into the gap below the entire header (including search, filters and tabs). The
body holds that gap while refreshing and returns when the indicator disappears.
The presentation is selected at the start of the pull; a collapsed large title
does not change the page's presentation.

With a large title, scrolling custom header, or no top chrome, pulling the content
down draws a black drop out of the Dynamic Island, or out
of the notch on iPhones that have one. Where the window has neither (iPhone
Duo, a sheet, landscape, other platforms) it comes out of the top edge.
In dark appearance, a thin translucent white outline separates the emerging
drop and detached circle from dark content. It does not outline the sensor
housing itself.

1. The drop holds a ring that fills clockwise from the top as the pull grows.
2. Once the ring is whole the drop pinches off into a circle that swells and
   breathes while it is held: a release will now refresh. Pulling back merges
   it into its anchor again.
3. Released, the circle rests level with the bar's controls and spins until
   the future completes.
4. The ring closes into a white disc with a check, then the circle merges back.

The drop floats over the chrome and never moves the content, and it ignores a
pull while a refresh is already running.

**Start it from code.** Give the scaffold a `PrismRefreshController` to
refresh without a pull, such as when a tab is tapped again. The drop leaves its
anchor, pinches off and spins exactly as after a released pull:

```dart
final refresh = PrismRefreshController();

PrismScaffold(
  onRefresh: feed.reload,
  refreshController: refresh,
  slivers: const [SliverToBoxAdapter(child: Text('Feed'))],
)

await refresh.refresh();
final isRefreshing = refresh.isRefreshing;
```

`refresh()` joins a refresh already running. The controller notifies listeners
when `isRefreshing` changes; dispose it when its owner is disposed.

**Report a failure.** A callback whose future completes with `false`, such as
`() => feed.reload()` for a `Future<bool> reload()` or an `async` block that
returns `false`, or one that throws, ends without the check and without the
success haptic: the spinner just returns. Any other value, or none, is a
success.

**Turn it on and off freely.** `onRefresh: canRefresh ? reload : null` keeps
the page's scroll position, focus and bar when it changes; the scaffold builds
the same tree either way.

**Haptics** mark four moments on iOS and Android: the drop starting to leave
its anchor, the pinch-off, releasing an armed pull, and a successful completion.
They go through the theme's `PrismHaptics` hook when you set one, as
`PrismHapticComponent.refresh` events of kind `refreshPulled`, `refreshArmed`,
`refreshReleased`, `refreshSucceeded` and `refreshFailed` (silent by default),
so an app can route them through its own
haptics setting or drop them.

`refreshReleased` plays a light impact by default. It fires once when an armed
pull is released, not for a programmatic refresh or a pull released below the
arming threshold. Consumers with exhaustive switches over `PrismHapticKind`
must handle this event when updating.

```dart
PrismThemeData(
  haptics: PrismHaptics((context, event) => appHaptics.play(event)),
)
```

It follows the scroll view that drives the bar (`scrollDepth`). `slivers` can
always be pulled; a `body` scroll view shorter than the window needs
`AlwaysScrollableScrollPhysics`. The indicator owns its animation resources; an
app-created refresh controller remains app-owned. The indicator is always black,
and its position follows the device and header layout.
`PrismSystemChrome.dynamicIsland` reports the island's frame, or null,
for your own island-anchored effects.

`header:` puts your own heading at the top of the slivers, such as a detail
page's icon and title; it scrolls away under the bar and the inline `title`
fades in once it has, as after a large title. The large title fades over 200 ms
with ease-in-out timing. As on iOS, a scroll that the user lets go of with the
large title row half scrolled settles the row: once the scroll comes to rest
past the row's middle the page animates on until the title collapses, and short
of it back until the title is fully expanded. The snap waits for a fling to stop
and for a finger to lift, applies only to the scroll view the title follows
(the slivers or the body list at `scrollDepth`, reversed lists included), and
is skipped when the content is too short to collapse the title, after a
programmatic scroll, and under Reduce Motion. A custom `header` does not snap. The inline title fades and rises 15 points with separate
native-fitted reveal/hide springs (`revealSpring` and `hideSpring`).

Automatic inline titles center when they fit between the controls, then align
to the leading edge when crowded to use the available space before truncating.
They lead by default when the bar has more than one action (toolbar items and a
`trailing` widget, in the bar or on the rail), and on the folded iPhone Duo
outside sheets; sheets there, the unfolded Duo and other iPhones center.
`PrismTitle` glass capsules retain their centered default. Set `titleAlignment`
to `leading`, `center` or `trailing`; directional alignment mirrors in RTL.
`largeTitleAlignment` independently controls the expanded title, leading by default.
Title widgets keep their own pointer and keyboard input. Only the active title
participates in focus and accessibility.

Use `PrismNavigationBarStyle.titleDisplayMode` with either scaffold or sliver
bars. The four values correspond to SwiftUI's toolbar title modes.

| Mode | iPhone Duo with a vertical bar | Horizontal bar |
| --- | --- | --- |
| `automatic` | Large type in the control row | Uses the supplied title widgets. The Duo's horizontal layout also expands a single `Text` title; any other title widget stays in the control row. |
| `inline` | Compact type in the control row | Compact type in the control row |
| `inlineLarge` | Large type in the control row | Large type in the control row |
| `large` | Large type in the control row | Large type in a separate row beneath the controls |

On the Duo rail, large titles use 28-point bold type, or 22 points with an
11-point subtitle. Compact titles use 17-point semibold type, or 15 points with
a 12-point subtitle; a `PrismTitle` keeps 17 points beside its subtitle. The
measured bar is 58 points: the title centres in its
48-point control row, and the 10 points beneath end the bar frame, where the
hard scroll edge and its hairline stop and the content starts. Text styles, row
height, padding, spacing and alignment still accept overrides. An explicit
`largeTitleExtent` with a supplied `largeTitle` keeps a separate expanded row in
automatic mode. Use `PrismSystemChrome.setVerticalBarBehavior` to select
the system's automatic or disabled vertical-bar behavior.

Automatic minimization hides a titled rail bar as content advances and brings
the same title back on reversal, including in sheets. Horizontal bars and
scaffolds with a custom `header` stay pinned automatically. A custom header's
compact title appears when the header crosses the bar. `never` pins the bar and lets an in-row large title
switch to compact type as content advances. Use `onScrollDown` to specify the
hide direction yourself. Pair it with `atScrollEdge` to return with the content
top. Automatic rail minimization follows the system's reversal behavior.
`onScrollUp` hides the bar when scrolling back toward the top and restores it
at the top or when content advances again.

Rail safe-area adjustment follows the bar by default. The folded Duo fixture
goes from 82 points of pinned clearance to 24 when minimized. The leading
scroll extent stays fixed, so the rows travel with the gesture while the
pinned clearance adjusts. A caller-owned `body` receives stable top padding
for the same reason. Horizontal bars keep fixed clearance by default. Use
`enabled` or `disabled` to choose the pinned clearance behavior explicitly.

A bar that hides on scroll down moves off-screen at full presence. The
scaffold's top edge shrinks to the status-bar edge where present and grows back
with the bar on reveal. On the outer Duo display the bar-owned edge disappears
with the bar. Rail controls in a scaffold remain fixed and accessories stay
interactive at the top. The Duo keeps 16 points between a top accessory and the
body by default, which `contentSpacing` can override. A top-docked tab bar follows the
navigation bar. Other docks remain independent. Minimization is scroll-driven
and also works with `scrollEdge: false`. Use `header` for custom page content
that scrolls away below the navigation bar. See [the measurements](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/navigation_bar_spec.json).

`trailing:` places a widget of your own before the action capsules, such as a
credits pill or a counter, centred on the control row 8 points from the first
capsule (or at the trailing edge without actions). An interactive heading, such
as a feed switcher with a menu, can use `title` or `leading`. The leading slot
takes any widget, bounded by the
actions and `trailing`, 12 points before them, so a long label ellipsizes
rather than running under them. An inline title taller than the bar's row,
such as a logo beside two lines at a large text size, scales down to fit the
row instead of overflowing it.

A text button in glass, such as Invite, also goes in `trailing:`; it stays in
the top bar on iPhone Duo, where only the icon actions move to the rail, and
there ends at the content's edge, the rail's 12 points from its column.

Toolbar items split the same way on a vertical rail, as SwiftUI's do: an item
with an icon moves into the rail, and a text-only item or custom widget stays
in a horizontal bar. A text `topLeading` item, such as Select All, keeps the
top bar's leading edge and a text `topTrailing` item, such as Done, its
trailing edge, each in the bar's own glass capsule. Bottom items that move
sit at the rail's bottom, a gap above any tab bar there, keeping their groups,
while the rest keep the bottom bar, as Photos keeps a "Show Selected" label
below its grid while Share and Delete move into the rail. A group moves only
when all of its items can, so related items share an axis. Override the
inference with `PrismToolbarItem(axisBehavior:)`, as SwiftUI's
`axisBehavior(_:)`: `horizontalOnly` for an item whose label alternates
between a symbol and text, `verticalPreferred` for a custom widget with a good
vertical form. Flexible spacers collapse on the rail; fixed spacers keep their
extent.

`hiddenScrollEdges` drops the scroll edge effect on the edges it names, as
SwiftUI's `scrollEdgeEffectHidden(_:for:)`: `{PrismEdge.bottom}` for a
floating selection bar whose glass needs no fade beneath it. `scrollEdge:
false` still turns both edges off.

### Glass titles and avatars

Changing `avatar` or `leading` animates between the above-avatar, inline-avatar,
and title-only layouts with the shared spring. When moving between the above
and inline positions, one avatar stays mounted and animates its position and
size with one visible overshoot (300 ms spring response, 0.22 bounce).
The capsule and scaffold use the same timing. The avatar child is laid out
at its declared destination slot size, so its own corner geometry remains
proportional; its painted size follows the transition while its state stays
mounted. It fades only when entering or leaving the title-only layout. The scaffold animates its title
height with the composition, including accessory and body placement. Keep the
same title widget identity to preserve the transition; rapid changes retarget the
spring, and Reduce Motion snaps to the new layout. The showcase's Conversation
page (Components › Navigation Titles) cycles through all three by tapping its
title.

`PrismTitle` puts the title in a glass capsule, as SwiftUI chat and
contact screens do. `child` is the title (usually `Text`, or any widget),
`leading` sits inside the capsule before it (a small avatar), and `avatar` sits
above it, with the capsule tucked 6 points under (a conversation header). Each
is optional except the title; `onPressed` makes the whole capsule one button.

```dart
PrismScaffold(
  title: PrismTitle(
    avatar: ClipOval(child: Image.asset('friday.png')),
    onPressed: openContact,
    child: const Text('Friday'),
  ),
  toolbar: [PrismToolbarItem(icon: const Icon(CupertinoIcons.phone), label: 'Call', onPressed: call)],
  body: conversation,
)

PrismScaffold(
  title: PrismTitle(
    leading: ClipOval(child: Image.asset('spacy.png')),
    child: const Text('Spacy'),
  ),
  trailing: PrismButton(label: 'Invite', onPressed: invite),
  body: conversation,
)
```

The avatar and leading are laid out in squares (64 and 22 points by default)
so the bar knows its height: with an avatar it grows below the control row,
which the leading control, actions and `trailing` keep, and the content starts
below the capsule. For an inline company avatar, use `leading` with
`PrismTitleStyle(leadingSize: 32)`. The leading is centred in the capsule's
height and treated as a circle, as far from the capsule's start as from its top
and bottom at every height. A rounded-square logo passes its
`leadingCornerRadius`, which moves it in until its corners clear the capsule's
rounded end by as much; `leadingPadding` sets exact insets instead and overrides
the radius. A scaffold or sliver bar's `subtitle` belongs
inside the glass capsule beneath the title text, as natively: the
title keeps its size and place, and the glass grows downward to hold the second
line, keeping the corner radius of the one-line capsule instead of becoming a
taller capsule. Adding or removing the subtitle springs the glass and the bar
together on the title's composition spring, so an avatar above stays still.
Inline capsules match the
bar's icon-button height by default (44 points on top bars, 48 on rails), using
adaptive vertical insets around logos and subtitle lines. Custom toolbar heights
are respected. Explicit title padding/minimum heights and larger accessibility
text can require a taller capsule. Sizes, padding and
glass come from `PrismTitleStyle`, on the title or app-wide in
`PrismNavigationBarStyle.titleCapsule`.

A static glass title uses toolbar optics, retaining refraction at compact heights.
A glass title reveals through its optical material presence, with its logo and
text following the same progress. It never passes through a whole-title opacity
or image-filter layer, so the backdrop stays live throughout the reveal.
Text and glass titles, and any page with an `accessory` (including one with no
top bar, such as a search header), take the full top scroll edge, down to the
bottom of the bar, so a glass title's capsule sits inside it. The fade past the
bar keeps bare text legible, so it runs below a text title, a large title or an
accessory; a glass title with nothing bare on the edge has its fade end at the
bottom of the glass instead (`topEdgeInset`). Actions-only bars
and bars minimized on scroll down without a reveal take a compact edge
over the status bar instead: it ends as far below the Dynamic Island as the
island sits below the screen's top edge (the status bar's bottom without an
island), so no page with top chrome is left without a top edge. Sheets have no
status bar beneath them and keep only the full edge. The bottom scroll edge is independent. On vertical-rail
layouts, ordinary automatic titles lead when the page has trailing actions and
center when it has none; glass titles remain centered and explicit alignment
wins.

Toolbar groups retain their full glass contour while their reserved layout
extent changes. The parent toolbar owns this transition for its groups;
standalone groups own their own. Activity badges without a count use the full native
badge height, placed consistently in horizontal and vertical bars. Counted toolbar badges grow inward from their trailing edge; tab/sidebar badge centers stay fixed as text grows.

A `slivers` page scrolls back to the top when its tab is tapped again and, on
iOS, when the status bar is tapped. `PrismTabReselection.maybeOf(context)`
reports reselections for anything else, such as focusing a search field. The
scaffold supplies the background, keyboard avoidance and these behaviours, so a
page needs no Material `Scaffold`; keep one (or a `Material` ancestor) only for
Material widgets that need it, such as ink effects or snack bars.

## Sliver app bar

`PrismSliverAppBar` is the scaffold's top bar as a pinned sliver, for
pages built on a `CustomScrollView`. Make it the first sliver:

```dart
CustomScrollView(
  slivers: [
    PrismSliverAppBar(
      title: const Text('Library'),
      largeTitle: const Text('Library'),
      toolbar: [PrismToolbarGroup(items: [activity]), PrismToolbarGroup(items: [share, more])],
      accessory: PreferredSize(preferredSize: const Size.fromHeight(48), child: tabs),
    ),
    SliverList.builder(
      itemCount: 30,
      itemBuilder: (context, index) => ListTile(title: Text('Item $index')),
    ),
  ],
)
```

It takes `leading` (or implies a back or close button), `title`,
`largeTitle`, `subtitle`, `toolbar`, `trailing`, `accessory`, `sheet`, `backgroundColor`,
`scrollEdge`, `scrollEdgeStyle` and `navigationBarStyle`, with the scaffold's
measured geometry: 16-point edges, the 44-point control row under the status
bar, a 52-point large title row that rides the scroll before the titles swap
on a timer, and 16 points of clearance before the content. It places its controls and
titles with the scaffold's own row layout, so they stay inside the horizontal
safe area and the navigation bar's `contentPadding`, beside a corner status bar
and clear of a system rail, exactly as in a `PrismScaffold`. A sliver cannot
reach into the rail, so on a rail layout its toolbar stays in the bar. The bar's glass and
its edge effect share one glass group; the controls refract the blurred, faded
content painted by that effect.

### Page background and status bar

Like a native page, a `PrismScaffold` is opaque: it paints
`PrismColors.systemBackground` (white, or black in dark appearance) behind the
body, so the previous route does not show through during a push, and its scroll
edges fade toward the same color. On an elevated surface, such as a
`CupertinoSheetRoute`, which paints no surface of its own, dark appearance uses
the elevated `#1C1C1E` instead. `backgroundColor`, then
`PrismScaffoldStyle.backgroundColor` (through `style` or the theme's
`scaffold`), replace it; pass `PrismColors.systemGroupedBackground` behind
form sections. A fully transparent color, such as `Color(0x00000000)`, paints
nothing and leaves the scroll edges blurring only; use it for a page over a
wallpaper or an embedded preview.

The outermost scaffold also sets the status bar style: dark content on a light
page and light content on a dark page, following `PrismTheme.brightnessOf`.
Nested scaffolds leave it alone. Set `PrismScaffoldStyle.systemOverlayStyle` to
choose a style, or `setsSystemOverlayStyle: false` to leave the status bar to
the app, for example when it calls `SystemChrome.setSystemUIOverlayStyle`.

## Adaptive layout

`PrismScaffold` places a `tabBar`, typed `toolbar` content and a
`leading` control over a full-window `body`. Consecutive `PrismToolbarItem`s
share a capsule; explicit `PrismToolbarGroup(items: [...])` entries create
separate capsules. An empty group draws nothing and materializes in when it gains
an item. In the iPhone Duo rail, groups stack, and the items that do not fit
fold into one "More" menu at the rail's end (see [Overflow](#overflow)). With no `leading`, a route that
can pop gets a `PrismBackButton`: a glass back chevron, or a close mark
on a fullscreen dialog, popping through `Navigator.maybePop`. Pass
`automaticallyImplyLeading: false` to suppress it, or your own
`PrismBackButton(icon: ...)` for a custom glyph.

Hold the back button to open a native menu of the earlier pages in the same
navigator, nearest first, as UIKit does; choosing one pops back to it. The tap
still pops one page, and VoiceOver offers the menu as a "Show menu" action. A
page is listed under the title from `PrismScaffold.historyTitle` (or
`PrismSliverAppBar.historyTitle`), else its route's title, such as
`CupertinoPageRoute(title: ...)` or `CupertinoPage(title: ...)`. Pages without
either are left out: a route's `settings.name` is an identifier such as `/`,
not a title. Pages are listed when their scaffold, sliver app bar or back
button has built, in the order they first built. A page whose `PopScope`
blocks popping stays, and its `onPopInvokedWithResult` hears the attempt. The
close button of a fullscreen dialog has no history.

```dart
PrismScaffold(
  title: const Text('Mailboxes'),
  historyTitle: 'Mailboxes',
  slivers: [...],
)
```

Pass `PrismBackButton(menu: ..., onSelected: ...)` to show your own menu
instead, with `onSelected` receiving the chosen action's value, or set
`PrismToolbarStyle(showsBackHistory: false)` in the theme to turn the history
off.

To use an icon pack's glyphs everywhere, including the implied button, set
them in the theme:

```dart
PrismThemeData(
  toolbar: PrismToolbarStyle(
    backIcon: Icon(MyIcons.chevronLeft),
    closeIcon: Icon(MyIcons.close),
    backIconMirrors: false,
  ),
)
```

The back glyph is shifted `backIconShift` (.5) points toward its tip so its
mass reads centred; the close mark is not shifted.

| Window | Placement |
| --- | --- |
| iPhone, portrait or landscape | Actions in a 44 pt top bar, tab bar floating 21 pt above the bottom edge |
| iPhone Duo beside its sensor bar, folded or unfolded | Actions and an icon-only tab bar stacked in a 48 pt rail inside that side's safe area |

On iOS 27.1 and later the plugin reports where UIKit itself would put its
bars: `UITraitCollection.verticalBarEdge` picks the rail and its edge
(including the left edge for an app on the left of Split View, and horizontal
bars on the inner display in portrait), and the status bar's reserved region
sets where the rail's actions begin. Elsewhere, `PrismChromePlacement.resolve`
picks the rail when one side's safe area is at least 48 pt deeper than the
other. Pass `placement` to force one. The [adaptive layout
measurements](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_adaptive_layout.md) record the native frames this follows.

The body receives `MediaQuery.padding` that includes the space the chrome
covers plus 12 points below the top bar's capsules (16 beside a rail or
sidebar), so scroll views keep content clear while it still shows through the
glass; see [Content under glass](#content-under-glass). Its `viewPadding` is at
least as large, so `SafeArea(maintainBottomViewPadding: true)` clears the bars too. When the device is partly folded, the fold reaches the body as a
`MediaQuery.displayFeatures` entry; `DisplayFeatureSubScreen` keeps content out
of it. Read `PrismScaffold.placementOf(context)` to adapt your own layout.
For overlays outside the body, such as a sheet's drag handle, use
`PrismScaffold.contentInsetsOf(context)` to align with its content area.
This includes physical safe insets and the rail's minimum width, but not measured
top/bottom bar coverage. The body's `MediaQuery.padding` already includes both;
do not add these insets again there. An explicit `placement` argument overrides
the nearest scaffold or system placement.

A scaffold nested in another scaffold's body shares its window: it inherits the
host's rail, safe area, size class and status bar reserved regions. To draw a
page as its own window instead, such as a scaled phone preview, give it its
own `MediaQuery` and wrap it in `PrismSystemChromeScope`:

```dart
MediaQuery(
  data: MediaQuery.of(context).copyWith(
    size: const Size(360, 460),
    padding: const EdgeInsets.only(top: 20),
    viewPadding: const EdgeInsets.only(top: 20),
    displayFeatures: const [],
  ),
  child: const PrismSystemChromeScope(child: LibraryPage()),
)
```

Scaffolds inside the scope take their safe area from that `MediaQuery` alone,
place their chrome as if no system report existed, ignore the device's Dynamic
Island and leave the status bar style to the host. Pass `data` to simulate a
`PrismSystemChromeData` report inside the scope, for example a rail with
`PrismSystemChromeData(verticalBarEdge: AxisDirection.right)`.

When the rail is too short for both the actions and the tab bar, the actions
collapse into one "More" item whose native menu lists them, as native bars do
before compressing the tab bar. A menu item becomes a submenu whose choices
still reach its `onSelected`, and a disabled item becomes a disabled row.

Inside the scaffold, `PrismTabBar` and the actions group adopt the
placement's axis. Set `axis` on either widget to choose it yourself. A vertical
tab bar is icon-only; labels remain the accessible names. Arrow up and down move
between its tabs, and it reads top to bottom in both text directions.

The scaffold hides a bottom tab bar while the keyboard is up and adds the
keyboard height to the body's bottom padding. Native popup menus close when the
window resizes, as UIKit menus do.

Pass the `PrismTabBar` itself as `tabBar`: the sidebar, `tabBarSearch` and
`tabBarAccessory` read its tabs. To put your own widget around the bar, for
example to animate or measure it, use `tabBarBuilder`:

```dart
PrismScaffold(
  tabBar: PrismTabBar(tabs: tabs, selectedIndex: index, onSelected: select),
  tabBarBuilder: (context, tabBar) => MyBarEffect(child: tabBar),
  body: body,
)
```

The builder wraps the bar wherever the scaffold draws it as a bar or rail. The
sidebar lists the tabs without it.

Set `tabBarPlacement: PrismTabBarPlacement.sidebar` to list a
`PrismTabBar`'s tabs in a leading sidebar while the window has regular
width, such as the unfolded iPhone Duo. Apple suggests it for
information-dense apps. The sidebar is a frosted glass panel over full-width
content. Its toggle slides it away while the content reflows into the space,
with the native spring; a toggle that materializes at the top leading corner
brings it back. Both toggles sit at the top of the navigation bar, 20 points in
from their edge, so the button keeps its height as the sidebar hides and shows.
The rows scroll under the home indicator and the last one rests above it. As
natively, the tabs stay out of the tab bar and rail while the sidebar is hidden. Reduce Motion skips the slide. Regular width comes from
UIKit's size class on iOS 27.1, or a 700 pt window elsewhere.

### Content under glass

A `body` fills the window and the toolbar, tab bar, rail and `bottomBar` float
over it. The space they cover reaches the body as `MediaQuery.padding`. A
vertical `ListView` or `GridView` with no `padding` turns its top and bottom
into scroll padding, so the first and last items rest clear of the bars and
scroll under them.

An explicit `padding` replaces those insets: the first row starts under the
toolbar and the last ends under the tab bar or `bottomBar`. Add your padding to
the published one, read from a context inside the body. The page's own
`context` sits above the scaffold and sees only the window's insets.

```dart
PrismScaffold(
  title: const Text('Maya'),
  bottomBar: composer,
  body: Builder(
    builder: (context) => ListView(
      reverse: true,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12) +
          MediaQuery.paddingOf(context),
      children: newestFirst,
    ),
  ),
)
```

- Adding all four sides also keeps rows beside a side rail; a list with no
  `padding` applies only the top and bottom.
- `reverse: true` keeps top and bottom physical: the newest message, at index
  0, rests above the composer, and the oldest stops below the toolbar.
- Host a composer in `bottomBar` with its own horizontal padding. The scaffold
  sizes the bar to its content, keeps it above the keyboard and adds its height
  to the body's bottom padding, so a `PrismTextField(minLines: 1, maxLines: 5)`
  that grows, or a keyboard that opens, pushes the messages up rather than
  covering them.
- An explicit `padding` leaves the insets in the rows' `MediaQuery`; give a
  nested scroll view `padding: EdgeInsets.zero` so it does not add them again.

`slivers:` avoids the arithmetic for ordinary pages: the scaffold applies the
insets on all four sides, and a `SliverPadding` adds to them instead of
replacing them. Use `body` when the scroll view must be your own, such as a
reversed list. The showcase's Conversation page combines a reversed list, a
growing composer and a row of colour that passes under both bars.

### Your own sheets, dialogs and bars

`PrismSystemChrome` exposes what UIKit reports, so screens that don't use
the scaffold can follow it too. Put it in your app's builder:

```dart
CupertinoApp(
  builder: (context, child) => PrismSystemChrome(child: child!),
  home: const Home(),
)
```

- Dialogs, popup menus and modal sheets then avoid an active fold: it is added
  to `MediaQuery.displayFeatures`, which Flutter's routes and
  `DisplayFeatureSubScreen` already respect.
- `PrismSystemChrome.of(context)` returns a `PrismSystemChromeData`:
  `verticalBarEdge` (left, right or null), `hasVerticalBar`, and the
  `occlusions` (status bar, camera) and `divisions` (fold) as
  `PrismReservedRegion`s with a frame, interactive margins and an `active`
  flag. Use them to place custom bars or sheet controls on the same edge as the
  system's vertical bar and below the status bar. `layoutMargins` is the
  window's minimum leading and trailing layout margin (UIKit's
  `systemMinimumLayoutMargins`): 16 points on a 402-point iPhone, 20 on the
  folded iPhone Duo, and 16 when the platform reports none. Page titles sit on
  its leading side.
- `PrismSystemChrome.listenable` gives the same report outside widgets.
- `PrismSystemChrome.deviceGlassTintAmount` is the device's Liquid Glass
  setting (0–1, null where iOS has none). Glass follows it already; read it to
  match your own surfaces, or override it with `PrismThemeData.glassTint`.
- `PrismSystemChrome.reduceTransparency` is the device's Reduce Transparency
  setting, on every iOS version. Glass turns opaque while it is on; override
  it with `PrismThemeData.reduceTransparency`.
- A `PrismScaffold` inside a sheet lays out its own rail too.
- `PrismSystemChromeScope` replaces the report for a subtree that pretends to
  be another window; see [Adaptive layout](#adaptive-layout).
- To keep interactive content off a bent fold, read
  `MediaQuery.displayFeaturesOf(context)` for a feature in
  `DisplayFeatureState.postureHalfOpened` and lay out on either side of its
  bounds. The showcase's `PageLayout` keeps its column on the wider side
  of the fold this way. Scrolling content may cross the fold.

The report is null on other platforms, before iOS 27.1 and without the plugin.

To keep horizontal bars for a screen better served by them, such as a
full-screen video player, use the package's native Flutter view-controller subclass and call
`PrismSystemChrome.setVerticalBarBehavior(PrismVerticalBarBehavior.disabled)`.
It returns false where it can't apply. Apple asks that this be a stable choice,
not one that changes as people navigate.

## Toolbar composition

`PrismToolbarItem` renders its label when `icon` is omitted. Native menus use
`.menu`; `.custom(child: ...)` hosts app-owned input without a second gesture or
semantics owner. Custom content has no additional glass unless placed inside an
explicit `PrismToolbarGroup`. `extent` sets its main-axis extent inside a group;
ungrouped custom content may size intrinsically.

`PrismScaffold.toolbar` and `PrismSliverAppBar.toolbar` accept
`List<PrismToolbarContent>`. Items default to the top trailing region. Set
`placement` to `topLeading`, `principal`, `bottomLeading`, `bottom` or
`bottomTrailing`. Principal content replaces the inline title while the large
title remains independent. Bottom regions form a window footer in a scaffold;
in a sliver app bar they form a pinned row below the accessory. In a
scaffold's footer, `bottom` content sits on the window's center whatever the
leading and trailing groups beside it take, and those groups keep the native
bottom toolbar's 28-point side margin, clear of the display's rounded corners.
The floating tab bar keeps its own measured 21-point margin at the sides and
bottom.

Consecutive loose actions share one capsule. `PrismToolbarGroup(items: [...])`
starts a separate capsule, with an optional local `style`. A
`PrismToolbarItem(prominent: true)` action, such as Done or Add, always stands
alone in a capsule of tinted glass, like a native `.glassProminent` bar button.
`role: PrismButtonRole.confirm` gives an item that look by meaning; `prominent`
is the look alone, so `prominent: true, role: PrismButtonRole.destructive`
makes a prominent red action. It splits the loose run or
group it is declared in, and the items before and
after it form their own capsules, in every placement including the rail. It is
tinted with the theme accent and draws a white glyph, as a prominent
`PrismButton` does; the theme's `PrismButtonStyle.tintColor` and
`foregroundColor`, then the toolbar style's `glass` tint and `foregroundColor`,
then the item's `foregroundColor` override them. A prominent capsule never
grows out of, merges with or morphs into glass of another tint, on the page or
across a route transition; it materializes in place instead. An item with
`role: PrismButtonRole.close` and no icon shows the close glyph, a
`destructive` one draws the system red (white on a red capsule when
prominent), and `cancel` keeps the regular look. A confirm item with a text
label stays a text capsule, so on the iPhone Duo it stays in the top bar like
other text items. `PrismToolbarItem(sharedBackground: false)` takes an item,
such as an account avatar, off the glass, as SwiftUI's
`sharedBackgroundVisibility(.hidden)` does: it splits the capsules around it
like a prominent item and keeps a standalone item's slot, hit area, badge and
semantics, but draws no glass. Its icon may be larger than a glyph, up to the
slot's inner extent. It does not take part in route transitions, so a toolbar
holding one slides with its page. Fixed and flexible
`PrismToolbarSpacer`s separate capsules; flexible space uses a bounded main axis
and collapses under unbounded constraints. A standalone toolbar respects list
order and ignores placements. Long intrinsic toolbars scroll along their axis.
Give stateful custom entries a stable `key` when reordering them.

See the [1.0 migration guide](migration-1.0.md) for API changes.

### Overflow

When the iPhone Duo rail runs out of room, its icon actions fold into a "More"
menu that ends the rail, as native toolbars move items into their overflow menu.
By default the rail folds only as many items as it must, from the end.
`PrismToolbarItem(overflow:)` changes that per item, after SwiftUI's
`visibilityPriority(_:)` and `ToolbarOverflowMenu`:

- `PrismToolbarOverflow.priority(n)`: lower priorities fold first and equal
  ones from the end. `PrismToolbarOverflow.automatic` is priority 0.
- `PrismToolbarOverflow.never`: the item stays in the bar. If the remaining
  items still do not fit, the rail scrolls.
- `PrismToolbarOverflow.always`: the item only appears in the overflow menu, in
  every layout. Any toolbar, including a standalone `PrismToolbar`, ends with a
  "More" item when it has such items.

`PrismScaffold(overflowMenu: [...])` adds menu-only elements, such as
`PrismMenuSection`s and `PrismMenuDivider`s, after the folded items; any element
keeps the "More" item in the trailing toolbar. Folded items keep their label,
enabled state, selection (a checkmark) and destructive role, and a folded menu
item becomes a submenu whose choices still reach its own `onSelected`. Name the
item with `PrismScaffold.overflowLabel` and replace its glyph with
`PrismToolbarStyle.overflowIcon`. Custom items never fold.

```dart
PrismScaffold(
  toolbar: [
    PrismToolbarItem(
      icon: const Icon(CupertinoIcons.share),
      label: 'Share',
      onPressed: share,
      overflow: const PrismToolbarOverflow.priority(1),
    ),
    PrismToolbarItem(
      label: 'Archive',
      onPressed: archive,
      overflow: PrismToolbarOverflow.always,
    ),
  ],
  overflowMenu: [
    PrismMenuSection(children: [
      PrismMenuAction<void>(title: 'Export', onSelected: export),
    ]),
  ],
  body: body,
)
```

### Shared capsule

```dart
PrismToolbar.group(
  style: const PrismToolbarStyle(
    size: PrismToolbarSize.navigation,
    spacing: 10,
    iconSize: 24,
  ),
  items: [
    PrismToolbarItem(label: 'Previous', icon: const Icon(CupertinoIcons.chevron_left), onPressed: previous),
    PrismToolbarItem(label: 'Next', icon: const Icon(CupertinoIcons.chevron_right), onPressed: next),
  ],
)
```

Navigation/bottom presets are 44/48 points high. Style can override height,
inset, spacing, shapes, colors, material and motion. Each item has its own extent,
key, selected flag and optional literal foreground. A group with one item and
an icon and no explicit `extent` is a circle as tall as the bar (44 or 48 points), like a lone
native bar button; give the item an `extent` to keep a wider capsule. Narrow groups scroll rather
than shrink icons. Direct `size` wins over the theme, even when explicitly bottom.
Null callbacks disable individual actions; menu items use `enabled: false`.

Items may come and go: an item added to `items` materializes in while the
capsule widens, and a removed one leaves the same way. Items are matched by
`key`, else by `label`. An empty list materializes the whole capsule away and
draws nothing, so a list whose items all depend on state is fine. In an action-only
toolbar, regrouping the same ordered actions updates horizontal bars at once.
On the vertical rail, a new capsule materializes around its action and a
rejoining capsule grows as the action enters. Only one copy of each action is
drawn. Use keys or distinct labels to identify actions. Toolbars containing
spacers or unidentified custom content use the regular insertion and removal
transitions.
`PrismToolbarStyle.itemTransition: PrismTransition.identity` swaps at once, as
Reduce Motion does; `itemTransitionStyle` sets the springs.

A capsule added to a toolbar grows from the nearest existing capsule and
shrinks back into it when removed. With no neighbor it materializes in place.
Keep an explicit group key when its items and position can both change.

`PrismScaffold` carries its top action capsules through ordinary page pushes
and pops. A surviving capsule anchors new and departing glass, including an
existing Back button on the Duo rail. Inside a capsule that stays, a glyph
that leaves shrinks to 0.2 scale about its centre and fades, a glyph that
arrives grows from 0.2 scale at its final centre, and the capsule bulges about
16 points wider and 1.2 times taller before settling with a small undershoot;
an identical capsule does not change. A capsule with no counterpart and no
neighbour materializes from, or dematerializes to, 1.2 times its height and up
to 16 points of extra width in place. These run on the springs measured from
UIKit and on their own clock from the start of the transition, so a longer or
shorter route animation does not stretch them. The leading capsule flies the same way: a leading
item and the Back button share one capsule at the leading edge, so the item's
glyph leaves and the chevron arrives inside it, and back on pop. With no
leading item on the page below, the Back button materializes in place on push
and dematerializes on pop instead of sliding with its page. The effect applies
to standard icon and text actions and to a `PrismBackButton`, back or close,
on full opaque pages; dialogs, sheets, fullscreen dialogs and routes
without a transition never take part. Under Reduce Motion the items still stay
in place and cross-fade at a fixed size, with no scale or bulge; a capsule
that changes width springs to it at its own height.

A glyph may be any widget, including an app's own icon widget that reads
`IconTheme`; the flight draws a second copy of it under the same inherited
themes, so it must not carry a `GlobalKey`. An `Icon` is the same glyph on two
pages when its `IconData` matches. A keyed custom glyph is the same when its
type and key match, and an unkeyed one when its type matches on the same item
(the item's key, else its label). An unkeyed glyph that changes on one item
switches halfway through the flight instead of swapping, so key custom glyphs
by what they show, for example with a `ValueKey` of the symbol they draw.

The bottom bar flies the same way when it is made of toolbar items (the
`bottomLeading`, `bottom` and `bottomTrailing` placements) and `bottomBar` is
empty or a `PrismToolbar` of standard items. Its capsules stay in place across
a push or pop: an identical item keeps its capsule and cross-fades its glyph
through 0.7 scale, a changed item swaps glyphs at 0.2 scale in a bulging
capsule, and a bottom bar on one page only materializes or dematerializes in
place. Any other `bottomBar` widget slides with its page.

During an interactive back swipe the bar items of the page being swiped away
stay in place at full opacity and size; only a capsule that also exists on the
page below moves, about half the swipe's progress toward its place there, its
glyphs riding with it, and a capsule that will merge into a neighbour moves
toward it so the group's liquid merge joins them. Releasing to complete the
pop runs the morph above from that geometry; releasing to cancel returns the
capsules with the page. A morph still running when the route animation ends
finishes over the resting bar, which stays tappable underneath.

The flight runs between two opaque `PageRoute`s of one navigator that has a
`HeroController`, as Flutter's `Hero` does. A route that is not a `PageRoute`
(a custom `ModalRoute` that expands a card into a page, for example), a
dialog, a sheet or a route without a transition never takes part, and its
toolbars move with its page. A nested navigator, such as one per tab, has no
`HeroController` unless the app gives it one: pass `HeroController()` in its
`observers` or wrap it in `HeroControllerScope` to fly its toolbars too.

An app that animates whole pages as still images (a `SnapshotWidget` or a
`toImage` capture taken when the transition starts) sees the toolbar doubled
or missing during that transition, because the flight hides the page's own
toolbar while it draws the travelling one. Wrap those pages in
`HeroMode(enabled: false)`: every flight slot (leading, trailing, rail and
bottom) is then off for the subtree, and its toolbars slide with the page as
before.

Several capsules in one bar are one `PrismToolbar`, with typed content
laid out with style `groupSpacing` (default 12) between them. An empty group can
reserve its place in the content list while its capsule is hidden:

```dart
PrismToolbar(
  size: PrismToolbarSize.navigation,
  content: [
    PrismToolbarGroup(items: [if (hasSuggestions) suggestionsItem]),
    PrismToolbarGroup(items: [sortItem, moreItem]),
  ],
)
```

## Scroll edge effects

iOS softens content scrolled under a bar with a progressive blur and a partial
fade, strongest at the edge and dissolving a little below the bar. The bar's
glass controls refract the blurred, faded content painted beneath them.

`PrismScaffold` draws this effect under its top bar while the body's
outermost scroll view is scrolled, fading toward its background (a
transparent one blurs only). `scrollEdge: false` turns it off and
`scrollEdgeStyle`, or the theme's `scrollEdge`, tunes it. A scaffold bottom bar
always uses the soft variant, including when its top edge is hard;
`scrollEdge: false` disables both edges. The defaults are
measured from iOS 27's own effect ([spec](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_scroll_edge_spec.md)): a
3-point variable blur and a half-opacity fade held over the top third of the
strip and falling along a smoothstep over its last 98 points, a 32-point haze
blended in at half opacity, 50 points of reach below the bar, and a 16-point
scroll over which it arrives (the reveal is this package's; native shows it as
soon as content is beneath).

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
[rendering](rendering.md#shared-captures-and-edge-effects).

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

## Search

```dart
PrismSearchField(
  controller: searchController,
  focusNode: searchFocus,
  placeholder: 'Search ideas',
  onChanged: filterIdeas,
  onSubmitted: submitSearch,
  onCancel: closeSearch,
  textInputAction: TextInputAction.search,
  style: const PrismSearchStyle(height: 52, showClearButton: true),
)
```

Controller/focus nodes are optional; dispose only the ones your app creates.
The widget owns its omitted resources. It supports input formatters, keyboard
type/action, capitalization, suggestions/autocorrect, read-only input, alignment,
editing/tap callbacks and custom prefix/suffix widgets. A supplied suffix replaces
its clear action; `suffixBuilder` can keep or replace it instead. `onCleared` fires after a nonempty field is cleared, alongside
`onChanged('')`. Cancel clears when necessary, unfocuses, then calls `onCancel`.

Style can change text/placeholder colors, icon/cursor/clear colors, geometry,
material, contour, focus spring and clear/cancel action sizing. Set
`showCancelButton` and `restingInset` in `PrismSearchStyle` to override inherited values. Cancel is hidden
when it cannot fit. Cancel shows while the field is focused; on a search screen
of its own, `PrismSearchStyle(cancelVisibility: PrismSearchCancelVisibility.always)` keeps it
visible and tappable while unfocused, so `onCancel` can close the screen
(tapping it also clears the field). Give search a bounded width and handle keyboard avoidance in
the parent. Native bottom search uses a parent inset of 8 and resting inset of 20.

### Scopes and tokens

```dart
enum Scope { all, mail, files }

final query = PrismSearchController<Tag>(
  tokens: [PrismSearchToken(value: Tag.photos, label: 'Photos', icon: CupertinoIcons.photo)],
);

PrismSearchField(
  controller: query,
  scopes: PrismSearchScopes<Scope>(
    label: 'Search in',
    selectedValue: scope,
    onValueChanged: (value) => setState(() => scope = value),
    children: const {Scope.all: Text('All'), Scope.mail: Text('Mail'), Scope.files: Text('Files')},
  ),
  onTokenRemoved: (token) => refilter(),
)
```

`scopes` shows a glass `PrismSegmentedControl` under the field while search is
active: while the editor is focused, and always when
`PrismSearchCancelVisibility.always` pins the search open. It grows in on the
focus spring, 12 points below the capsule, fills the field's width and belongs
to the field's tap region group. The selection is parent-owned like any
segmented control. Give `PrismSearchScopes` its type argument
(`PrismSearchScopes<Scope>`) so the callback receives your type, and leave room
for the bar when the field sits in a fixed-height slot such as an `accessory`.
`PrismSearchStyle.scopeSpacing` and `scopeStyle` restyle the bar.

Tokens live in a `PrismSearchController`, a `TextEditingController` that also
holds typed `PrismSearchToken`s; pass it as `controller` and add tokens with
`insertToken`, `tokens =` or `removeTokenAt`. The field draws them as chips
before the text and hides the placeholder while any are present. Backspace at
the start of the text selects the last token and a second backspace deletes
it; tapping a chip selects it. Each chip is a semantics element named by its
label with a Delete custom action. Clear and cancel remove tokens as well as
text (`PrismSearchController.clear` does the same), and `onTokenRemoved`
reports every token the user removes. On iOS, Flutter's engine does not report
a software-keyboard backspace when the caret is already at the start, so there
token deletion relies on a hardware keyboard, the Delete action or the clear
button.

### Minimized search

```dart
Row(
  children: [
    PrismToolbar.group(items: [filter, sort]),
    const SizedBox(width: 8),
    Expanded(
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: PrismSearchField(minimized: true, onChanged: filterIdeas),
      ),
    ),
  ],
)
```

`minimized: true` rests search as a lone glass toolbar button with a magnifier,
the way `searchToolbarBehavior(.minimize)` does: a 48-point circle, the measured
size of a lone bottom toolbar item. Tapping it focuses the editor, and the field
widens out of the button on the focus spring while the button fades away. The
field stays open while it is focused or holds text or tokens; cancel clears it
and it shrinks back into the button. A pinned search
(`PrismSearchCancelVisibility.always`) never minimizes. The editor stays
mounted throughout, so focus, the keyboard connection and the text survive, and
toggling `minimized` keeps it mounted too. Under Reduce Motion the field opens
and closes without animating. While minimized the field is as wide as the
button when its parent allows it and grows to the width it is offered, so put
it in a bounded slot: `Expanded` puts the button at the slot's end, and an
`Align` inside it lets neighbours keep their place. The button is named by
`PrismLocalizations.searchButtonLabel`. Hide neighbouring toolbar items from
`onFocusChange` if search should take the whole bar.

### Hosting autocomplete

The field owns its glass housing, focus spring, clear and cancel actions. Host
your own suggestions around it with these hooks:

- `fieldBuilder` wraps the glass capsule, excluding the resting inset and the
  cancel action. Its rect is the anchor for a dropdown: wrap the capsule in a
  `CompositedTransformTarget`, `OverlayPortal`, `TapRegion` or `Focus`. It runs
  on rebuilds, not per animation frame. Keep its structure stable; replacing
  ancestors of the field remounts the editor.
- `groupId` is the editor's tap region group. Give the dropdown's `TapRegion` the
  same group so a tap on a suggestion is not outside the field. The cancel
  action always belongs to the group. `onTapOutside` replaces the platform
  default for every other tap.
- `onFocusChange` reports focus transitions, not rebuilds or node swaps.
- `suffixBuilder` receives the field's own clear action, or null while clearing
  is unavailable. Return it, replace it (for example with a progress indicator)
  or return null. A direct `suffix` wins.
- For keys, supply a `focusNode` and set its `onKeyEvent`, or wrap the capsule in
  `Focus(onKeyEvent: ...)` through `fieldBuilder`.

```dart
final link = LayerLink();
final portal = OverlayPortalController();
final group = Object();

PrismSearchField(
  controller: query,
  focusNode: focus,
  groupId: group,
  onTapOutside: (_) => focus.unfocus(),
  onFocusChange: (focused) => focused ? portal.show() : portal.hide(),
  suffixBuilder: (context, clear) =>
      loading ? const CupertinoActivityIndicator() : clear,
  fieldBuilder: (context, field) => OverlayPortal(
    controller: portal,
    overlayChildBuilder: (context) => CompositedTransformFollower(
      link: link,
      targetAnchor: Alignment.bottomLeft,
      showWhenUnlinked: false,
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: TapRegion(groupId: group, child: suggestions),
      ),
    ),
    child: CompositedTransformTarget(link: link, child: field),
  ),
)
```

This snippet omits app state: `query`, `focus`, `loading` and `suggestions`
belong to your widget. Read `link.leaderSize` for the anchor's size, or measure
the capsule with a key placed through `fieldBuilder`.

## Text fields

`PrismTextField` is a general editor on a glass capsule. It owns its controller
and focus node unless you pass your own.

```dart
PrismTextField(
  placeholder: 'Your name',
  textInputAction: TextInputAction.next,
  style: const PrismTextFieldStyle(showClearButton: true),
  onChanged: (value) => setState(() => name = value),
)
```

Use `obscureText` for secrets, `maxLines` and `minLines` for multiline input
(the capsule becomes a rounded rectangle), and `maxLength`, `keyboardType`,
`autofillHints`, `prefix` and `suffix` as on any editor.

## Forms

`PrismFormSection` is an inset grouped section with the native row height,
margins, corner radius and separators. A `PrismTextField` placed in a section
drops its glass surface and lays itself out as a row.

```dart
Form(
  key: formKey,
  child: PrismFormSection(
    header: const Text('Account'),
    footer: const Text('We only use this to say hello.'),
    children: [
      PrismTextFormField(
        placeholder: 'Name',
        validator: (value) =>
            value == null || value.isEmpty ? 'Add a name' : null,
        onSaved: (value) => name = value,
      ),
      PrismTextFormField(
        rowLabel: const Text('Email'),
        placeholder: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
      ),
      PrismFormRow(
        label: const Text('Send updates'),
        trailing: PrismSwitch(value: updates, onChanged: setUpdates),
      ),
    ],
  ),
)
```

`PrismTextFormField` is a `FormField<String>`: it works with Flutter's `Form`,
`validator`, `onSaved`, `autovalidateMode` and `reset`, and shows its message
inside the row. Outside a section it is a glass field with the message below.
`PrismFormRow` takes a `leading` widget, a `label`, a `child`, a `trailing`
control and an `onTap`, and keeps 12 points between the parts it shows.

A labelled switch is a row with the switch trailing, as a native
`Toggle("Wi-Fi", isOn:)` in a list. A row without a `child` is one
accessibility element: VoiceOver reads its label with the trailing control's
state and activates that control, so the switch needs no `label` of its own.
Tapping the label does nothing, as in native lists. Put several independent
controls in `child`, where each keeps its own element. A `PrismFormRow` also
works outside a section when a labelled switch stands alone.

```dart
PrismFormRow(
  label: const Text('Wi-Fi'),
  trailing: PrismSwitch(value: wifi, onChanged: setWifi),
)
```

For a long list, put `PrismSliverFormSection` in a `CustomScrollView` or
`PrismScaffold.slivers`. It looks the same as `PrismFormSection` and takes the
same `header`, `footer` and `style`, but builds each row only as it nears the
screen.

```dart
PrismScaffold(
  title: const Text('Channels'),
  slivers: [
    PrismSliverFormSection(
      header: const Text('All channels'),
      itemCount: channels.length,
      itemBuilder: (context, index) => PrismFormRow(
        label: Text(channels[index].name),
        trailing: PrismSwitch(
          value: channels[index].notify,
          onChanged: (value) => setNotify(index, value),
        ),
      ),
    ),
  ],
)
```

Rows scrolled out of view are disposed, so a `Form` only validates the fields
on screen; keep long lists for settings and values, not for fields to check.

## Color wells

`PrismColorWell` shows a color inside a hue ring, as `UIColorWell` does, with a
checkerboard under translucent colors. On iOS a tap presents the system
`UIColorPickerViewController` through the plugin as a popover anchored to the
well, which UIKit adapts in compact width. The picker is native UIKit; Prism
does not draw one.

```dart
PrismColorWell(
  color: accent,
  title: 'Accent',
  onChanged: (color) => setState(() => accent = color),
  onChangeEnd: saveAccent,
)
```

`onChanged` runs for every selection while the picker is up, including while
the person drags; `onChangeEnd` runs once with the final color when the picker
closes. Opening another well's picker ends the first one's session with its
last color. Removing the well, or setting `onChanged` to null, closes its
picker without further callbacks. `supportsAlpha: false` hides the opacity
slider, and `title` heads the picker. The well is one button: its label is
`label`, else `title`, else `PrismLocalizations.colorWellLabel`, and its value
is the color's sRGB hex code with any opacity
(`PrismLocalizations.colorWellValue`). Its hit area is at least 44 points
square around the smaller swatch. Colors outside sRGB come back as
`ColorSpace.extendedSRGB`.

There is no native picker off iOS, so a tap there runs `onFallback`, where an app
can open a picker of its own and update `color`; with no `onFallback` the well is
disabled there. `onFallback` also runs on iOS if the plugin cannot present, for example
before the app has a window. Size the well, its ring and the gap inside it with
`PrismColorWellStyle` through `style` or theme `colorWell`.

## Tooltips

`PrismTooltip` shows a glass bubble after a hold, or a pointer hover, and
reports its message to assistive technology. With `enabled: false` it does
neither.

```dart
PrismTooltip(
  message: 'Check for anything new',
  child: PrismButton.icon(
    label: 'Refresh',
    icon: const Icon(CupertinoIcons.arrow_clockwise),
    onPressed: refresh,
  ),
)
```

The bubble sits above its target unless `PrismTooltipStyle.preferBelow` is set
or there is no room, and keeps clear of the screen edges and the safe area. It
listens without joining the gesture arena, so the control underneath still
receives its own tap when the finger lifts. Use `PrismTooltip.rich` for custom
content, and a `GlobalKey<PrismTooltipState>` to call `show` and `hide`
yourself.

Set `useRootOverlay` to show the bubble in the root overlay, above a tab bar
or toolbar hosted in an outer one.

The bubble is placed during layout, from where its target sits in that frame,
so it follows a target that moves, including one moved by an animated
transform or a route transition. Keep a `CompositedTransformFollower` out of
the path between the tooltip and its overlay: it positions only when the scene
is composed, so the bubble cannot track it, and debug builds report it.

## Platform and fold state

`PrismPlatform` reports what the host device says about itself. Values arrive
from the platform after launch, so read the listenables rather than caching.

```dart
ValueListenableBuilder<PrismOSVersion?>(
  valueListenable: PrismPlatform.iosVersion,
  builder: (context, version, _) =>
      Text(version?.isAtLeast(27, 1) ?? false ? 'Rail ready' : 'Classic bars'),
)
```

- `iosVersion`, `isIOSAtLeast`, `hasNativeLiquidGlass` and
  `supportsVerticalBars` answer capability questions; `Prism.isShaderSupported`
  says whether the renderer can run the glass shaders.
- `systemChrome` is the live `PrismSystemChromeData`: size classes, vertical
  bar edge, reserved regions, `hasHinge` and `posture`.
- `hingeAngle` is a separate listenable in degrees, 0 closed and 180 flat. Use
  it for per-frame effects; drive layout from `posture` and size classes, which
  do not change while the angle sweeps.

Hinge state comes from UIKit's `UIHingeInteraction` on iOS 27.1 and later. On
every other device `hasHinge` is false, `posture` is null and `hingeAngle`
stays null. Liquid Prism does not publish the fold into
`MediaQuery.displayFeatures` beyond what `PrismSystemChrome` already does for
an active division.

## Native menus

```dart
PrismButton.menu(
  label: 'More',
  menu: const PrismMenu(children: [
    PrismMenuAction<String>(title: 'Share', value: 'share', icon: PrismMenuSfSymbol('square.and.arrow.up')),
    PrismMenuAction<String>(title: 'Delete', value: 'delete', destructive: true),
  ]),
  onSelected: handleMenuValue,
)
```

Use `PrismToolbarItem.menu` inside a toolbar or `PrismMenuRegion` for custom
triggers. Pass `primaryAction` to either menu constructor to run it on tap and
open the menu on long press; VoiceOver then offers a "Show menu" action. UIKit owns the iOS popup; customize its model (symbols, subtitles,
sections, submenus, selected/disabled/destructive items and deferred actions),
not its renderer. See the [menu guide](native_menus.md) for setup and
callback/dismissal semantics.

Menus do not carry a result type, by design: one menu can mix actions whose
values have different types, so `PrismMenuAction<T>` types only its own
`value` and every menu `onSelected` callback receives an `Object?`. Match the
value to a type in the callback, or await `prismMenus.show<T>`, which casts the
selected value to `T` and throws a `TypeError` when it is not one.

```dart
PrismButton.menu(
  label: 'Sort',
  menu: const PrismMenu(children: [
    PrismMenuAction<SortOrder>(title: 'Newest', value: SortOrder.newest),
    PrismMenuAction<SortOrder>(title: 'Oldest', value: SortOrder.oldest),
  ]),
  onSelected: (value) {
    if (value case final SortOrder order) setOrder(order);
  },
)

final action = await prismMenus.show<String>(context: context, menu: shareMenu);
```

## Tab actions, feedback, badges and navigation titles

Tabs accept `onLongPressed`; a hold uses Flutter's `kLongPressTimeout`, returns
the pill to the selected tab and never selects on release. Use the package
callback instead of an icon GestureDetector. A null `onSelected` disables it.

Set theme `haptics: PrismHaptics((context, event) { ... })` for a shared app
feedback policy. Component `haptics: false` still silences feedback. Null retains
existing native calls. Segmented controls do not generate package haptics.

Text, RichText and Icon segments can opt into
`PrismSegmentedStyle(sizing: PrismSegmentedSizing.fitLabels)`; equal widths fit
the widest label and text scaling. Other widget labels need explicit width.

Add `badge: PrismBadge.count(7)`, `PrismBadge.text('New')` or an empty
`PrismBadge.dot()` to a tab or toolbar item. As on iOS 27, counts are never
shortened; pass `overflow: 99` to draw `99+`. A count is written by
`PrismLocalizations.formatBadgeCount`, which groups digits the way the app's
Material localizations do (1000 draws `1,000` in English and `1.000` in German)
and groups them with commas without Material localizations. The full count is
announced in the same format unless given a `semanticLabel`. A dot announces
`PrismLocalizations.newActivityBadgeLabel` unless given a `semanticLabel`.
Styles expose `badgeColor` and `badgeTextStyle`.

`PrismScaffold(title: Text('Inbox'), largeTitle: Text('Inbox'), body: list)`
adds a header that follows the outermost vertical scroll view, even with
`scrollEdge: false`. On a horizontal bar the large title scrolls away and
the inline title rises in. On the iPhone Duo rail the large title shares the
control row and returns on scroll reversal. Use `PrismTitleDisplayMode.inline`
with a single title to request compact type. The accessory sits
below the title rows. Keyboard height enters body padding once; the body's
bottom viewInset is consumed. Set `resizeToAvoidBottomInset: false` to delegate
keyboard avoidance to descendants.

See [feature contracts and adoption](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/package_features_spec.md) for per-item
changes, native measurements and remaining gaps.

## Spoken labels and localization

Prism speaks a few strings of its own: the back and close buttons, the search
placeholder and minimized button, the clear and cancel actions, the search
token Delete action, the toolbar overflow menu, the Show menu action, the
sidebar toggles, the refresh announcement, a dot badge, a count badge's
number, a loading button's busy value, a minimized tab bar's "Collapsed" value
and a color well's name and value. They come from `PrismLocalizations` and
follow the app locale at three levels.

1. With no setup, the strings Flutter already translates come from its
   localizations: the back label, search placeholder, clear and cancel actions
   and the "Collapsed" value from `CupertinoLocalizations`, and the close
   button, overflow "More", "Show menu", the token Delete action and badge
   digit grouping from `MaterialLocalizations`. An app that registers
   `GlobalMaterialLocalizations.delegates` gets them in every language Flutter
   ships; `GlobalCupertinoLocalizations.delegates` alone covers the Cupertino
   ones. The other strings are English. Without Flutter localizations, as in a
   bare `WidgetsApp`, every string is English.
2. A widget parameter overrides one string: `PrismBackButton.label`,
   `PrismSearchField.placeholder`, `clearLabel` and `cancelLabel`,
   `PrismTextField.clearLabel`, `PrismBadge.dot(semanticLabel:)`, and
   `PrismScaffold.overflowLabel`, `showSidebarLabel`, `hideSidebarLabel` and
   `refreshingAnnouncement`.
3. A `PrismLocalizationsDelegate` supplies the strings app-wide. Its builder
   receives the locale and the app's `CupertinoLocalizations` and
   `MaterialLocalizations` where the strings are used, and runs once per
   locale; extend `PrismDefaultLocalizations`, override only the strings you
   translate, and pass it those Flutter strings to keep Flutter's
   translations for the rest. `isSupported` limits the delegate to some
   locales; like any delegate, it should support each locale the app supports,
   or Flutter reports a warning in debug builds.

This delegate translates two strings into French and keeps Flutter's French
strings for the rest:

```dart
class FrenchPrismLocalizations extends PrismDefaultLocalizations {
  const FrenchPrismLocalizations([super.cupertino, super.material]);

  @override
  String get moreButtonLabel => 'Plus';

  @override
  String get refreshingAnnouncement => 'Actualisation';
}

PrismLocalizations prismStrings(
  Locale locale,
  CupertinoLocalizations? cupertino,
  MaterialLocalizations? material,
) => locale.languageCode == 'fr'
    ? FrenchPrismLocalizations(cupertino, material)
    : PrismDefaultLocalizations(cupertino, material);

CupertinoApp(
  supportedLocales: const [Locale('en'), Locale('fr')],
  localizationsDelegates: const [
    PrismLocalizationsDelegate(prismStrings),
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: home,
)
```

`GlobalMaterialLocalizations` comes from `package:material_ui` and includes
the Cupertino and widgets delegates. Pass a top-level or static builder so the
delegate can be `const`; a new builder reloads the strings. Your own
`LocalizationsDelegate<PrismLocalizations>` also works; a subclass it
constructs with no Flutter localizations uses English for every string it does
not override. A class that implements `PrismLocalizations` directly must
translate every string.

`PrismLocalizations.of(context)` returns the strings in effect. Labels resolve
when the widget builds, so a locale change updates them.

## Chrome layout overrides

`PrismNavigationBarStyle.titleAlignment` supports automatic, leading, center and
trailing alignment. `controlRowHeight` sets the minimum row height (44 by default),
`contentPadding` adds directional insets inside the safe area, and
`largeTitleExtent` replaces the typography-measured expanded row height.
`gutter` sets how far the inline and large titles stay from the bar's edges,
for example to line them up with page content. By default they sit on the
window's leading layout margin (`PrismSystemChromeData.layoutMargins`), as
native titles do: 16 points on iPhone, 20 on the folded iPhone Duo; sheets keep
16. Controls keep the measured
16-point edge, so move them with `contentPadding`. These fields apply to both
scaffold and sliver app bars.

Centered scaffold titles use the content area's center, shifting only as far as
needed to fit between the visible controls. A window's corner status-bar region
still bounds top-row controls, but does not move a sheet title below that region.

Pass `titleMenu: PrismMenu(...)` and `onTitleMenuSelected` to `PrismScaffold`
or `PrismSliverAppBar` for SwiftUI's `toolbarTitleMenu`. The inline title gains
the native indicator, a chevron in a filled circle 8 points after the text, and
opens the menu on tap. Title and indicator are centred, aligned and truncated
as one unit, and VoiceOver reads the title as a heading button. As natively,
the large title shows no indicator and does not open the menu. A `PrismTitle`
or principal toolbar title keeps its own content and ignores `titleMenu`.

`PrismScaffoldStyle`, through scaffold `style` or theme `scaffold`, controls
`tabBarMargin`, `tabBarAlignment`, `tabBarMaxWidth`, `bottomBarMargin`,
`bottomBarAlignment` and `bottomBarMaxWidth`, as well as the page
`backgroundColor` and the status bar's `systemOverlayStyle` and
`setsSystemOverlayStyle`. Margins replace the corresponding
package gaps; explicit zero is respected. Bottom content stays above the keyboard
or bottom tab dock. Cross-axis alignment determines where a compact bar sits.

`PrismTabBarPlacement.top`, `.bottom`, `.leading` and `.trailing` explicitly dock
tabs. Leading/trailing follow RTL and use vertical bars. `.automatic` preserves
system rail behavior; `.sidebar` keeps the existing adaptive sidebar. Body and
scroll-edge insets follow the dock. Bottom tabs hide while the keyboard is open;
top and side docks remain visible. Compact sizing remains the default.
`PrismTabBarSizing.fill` fills a bounded main axis; under unbounded constraints it
uses compact sizing. Vertical labels default to hidden but honor explicit
`labelBehavior`.

### Scaffold lab

The showcase's Scaffold Lab keeps its common heading, scroll behavior, accessory,
edge and action controls at the top. Expand the advanced sections to override:

- All `PrismNavigationBarStyle` fields: alignment, minimization and restoration,
  safe-area adjustment, geometry, four title/subtitle typography styles, reveal
  and hide springs, fade timing/curve, and title-capsule styling.
- `PrismScaffoldStyle` dock fields: tab and bottom-bar alignment, margins and width.
- All `PrismScrollEdgeStyle` fields, including material fade and edge motion.
- Title compositions, custom/implicit leading, trailing content, toolbar regions,
  tabs and dock placement, background, keyboard avoidance, RTL, body/sliver mode,
  nested scroll notification depth, and standalone `PrismSliverAppBar`.

Numeric overrides are disabled initially, preserving inherited/native values.
Switch an override off to clear it, or use **Reset to native defaults**. The
sheet button exercises the same page inside a sheet. Body mode owns its scroll
view and safe-area padding; refresh and custom scrolling headers use sliver mode.
The global showcase settings continue to control appearance and glass quality.

Large navigation titles scroll with the content and fade out over 200 ms with
ease-in-out when replaced. They do not receive the compact title’s blur or
15-point translation. The compact title uses its separate reveal/hide motion.
A custom `header` is ordinary scrolling content and has no added exit animation;
its disappearance triggers the compact title. See
[the navigation bar spec](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/navigation_bar_spec.json)
for native capture details.
