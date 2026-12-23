# Controls & menus

Buttons, switches, sliders, segmented controls, color wells, tooltips, tips, and native menus. See the [component guide index](../components.md) for imports and theme/style precedence.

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
visible label, put the switch in a `PrismFormRow` (see [Forms](forms_and_search.md#forms)).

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

`PrismTooltipStyle.showsArrow` gives the bubble an arrow that points at its
target, on one tooltip or on all of them through the theme.

## Tips

A tip points out a feature the person may not have found. `PrismTipAnchor`
shows one on glass beside a control. It grows out of its arrow, takes the side
with room, and keeps clear of the screen edges, the keyboard and an active fold.

```dart
PrismTipAnchor(
  tip: const PrismTip(
    title: 'Save as a favorite',
    message: 'Favorites are always at the top of the list.',
    image: Icon(CupertinoIcons.star),
  ),
  visible: showsTip,
  onDismissed: (reason) => setState(() => showsTip = false),
  child: favoriteButton,
)
```

You own `visible`. `onDismissed` says why the person is done with the tip: its
close button, one of its `actions`, a touch elsewhere, a touch on the control
itself, or an escape from assistive technology or a keyboard. The touch also
reaches whatever is under it. A tip on a page that is being pushed waits until
the page has arrived. Use `PrismTip.custom` for your own content.

Toolbar items and tabs take the same tip as a `PrismTipPresentation`:

```dart
PrismToolbarItem(
  label: 'Filter',
  icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
  onPressed: filter,
  tip: PrismTipPresentation(
    tip: const PrismTip(title: 'Filter your list'),
    visible: showsTip,
    onDismissed: (reason) => setState(() => showsTip = false),
  ),
)
```

An item that is folded into the More button does not show its tip.

`PrismTipCard` puts the tip in the page instead, with an optional `arrow`
toward its neighbour. The page closes the space when it is dismissed.

### Tours

`PrismTipSequence` shows several tips one at a time. Give each anchor, or
`PrismTipPresentation.sequence`, the same sequence and its own step, then call
`start`. A dismissed tip closes before the next one opens. A step whose control
is not on screen waits for it; `next` skips it and `end` stops the tour.

```dart
final tour = PrismTipSequence(['filter', 'compose'], onEnd: rememberTour);

PrismTipAnchor.sequence(
  sequence: tour,
  step: 'filter',
  tip: const PrismTip(title: 'Filter your list'),
  child: filterButton,
)
```

### When to show a tip

The package does not decide who sees a tip or remember that they did. Keep that
with the rest of your app's settings, for example:

```dart
bool get showsTip =>
    !settings.favoriteTipSeen && visits >= 3 && !hasFavorites;

void tipDismissed(PrismTipDismissal reason) {
  setState(() => settings.favoriteTipSeen = true);
}
```

Mark the tip as seen when the person uses the feature on their own, too.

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
not its renderer. See the [menu guide](../native_menus.md) for setup and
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
