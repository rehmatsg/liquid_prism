# Controls

Contents: shared contracts, buttons, switch, slider, segmented control,
search field, text fields and forms, colour well, tooltip and badges,
standalone tab bar, custom controls.

All controls share these contracts:

- The parent owns the value. Update state in the callback; a parent that keeps
  the old value rejects the change, and the control settles back.
- A null callback (or `enabled: false` where offered) disables every input
  path, including keyboard and accessibility.
- Borrowed controllers and focus nodes stay yours to dispose; omitted ones
  are created and disposed by the widget.
- Each control owns its gestures; the switch, slider thumb, segmented
  selection and tab bar claim drags even inside scroll views. Never wrap a
  control in `GestureDetector`, `InkWell` or another button.
- Hit areas stay at least 44 points even when the visible control is smaller.

## Buttons

```dart
PrismButton(label: 'Save', onPressed: save)
```

```dart
PrismButton.icon(
  label: 'Favorite',
  icon: const Icon(CupertinoIcons.heart),
  onPressed: toggleFavorite,
)
```

```dart
PrismButton(
  label: 'Delete',
  icon: const Icon(CupertinoIcons.trash),
  role: PrismButtonRole.destructive,
  size: PrismControlSize.small,
  autoLoading: true,
  onPressed: deleteDraft,
)
```

- `label` is the generated text and the accessible name. `child` replaces the
  generated content; a button with a `child` and no `label` needs a
  `semanticLabel`, which otherwise overrides only the spoken name. `icon` and
  `trailingIcon` sit beside the label. `PrismButton.icon` always takes a
  `label` as its name.
- `variant`: `regular` glass (default), `prominent` tinted glass for the main
  action, and the non-glass `bordered`, `borderless` and `plain` for buttons
  inside content such as cards, forms and list rows. `inset` is the tab bar's
  selected pill, for buttons inside a `PrismSurface`; do not stack glass buttons
  on glass or build the pill by hand. Do not wrap Cupertino or
  Material buttons to get those looks.
- `role` says what the action does and sets its look: `confirm` is prominent
  (and gets its own tinted capsule in a toolbar), `destructive` uses the
  system red, `close` supplies the system close glyph when no icon is given,
  `cancel` keeps the regular look. Roles change the look only; assistive
  technologies hear the label.
- `size`: `PrismControlSize.mini` to `extraLarge`; `small` (28 points) suits
  text actions in a bar's `trailing` slot. `PrismButtonStyle(sizing:
  PrismButtonSizing.fill)` fills a bounded width.
- `isLoading: true`, or `autoLoading: true` while the future from `onPressed`
  is pending, shows a spinner in place and ignores taps without disabling the
  button. Without either, async presses can overlap.
- `onLongPress` adds a long-press action; for a long-press menu use
  `PrismButton.menu(primaryAction:)` (see the menus reference).
- Regular glass labels use the label colour. Set
  `PrismButtonStyle(foregroundColor:)` for accent text, and `tintColor` to
  tint prominent glass or recolour the flat and inset variants.

```dart
PrismButton(
  label: 'Add to list',
  variant: PrismButtonVariant.bordered,
  size: PrismControlSize.small,
  onPressed: addToList,
)
```

`PrismButton.toggle` is an on/off button: regular glass while off, prominent
while on, announced as a toggle.

```dart
PrismButton.toggle(
  label: 'Bold',
  icon: const Icon(CupertinoIcons.bold),
  selected: bold,
  onChanged: (value) => setState(() => bold = value),
)
```

## Switch

```dart
PrismSwitch(
  label: 'Notifications',
  value: notifications,
  onChanged: (next) => setState(() => notifications = next),
)
```

`label` is the accessible name for a switch with no visible label. For a
visible label use a form row and leave the switch's `label` unset, or
VoiceOver reads the name twice:

```dart
PrismFormRow(
  label: const Text('Wi-Fi'),
  trailing: PrismSwitch(
    value: wifi,
    onChanged: (next) => setState(() => wifi = next),
  ),
)
```

The iOS On/Off Labels setting, the 220 ms minimum tap lift and the toggle
haptics are built in. `onChangeStart` and `onChangeEnd` report drags.

## Slider

```dart
PrismSlider(
  label: 'Volume',
  value: volume,
  max: 100,
  divisions: 20,
  semanticFormatterCallback: (value) => '${value.round()} percent',
  onChanged: (next) => setState(() => volume = next),
  onChangeEnd: saveVolume,
)
```

- Values are in the real range (`min`, `max`); `divisions` makes it stepped.
- A stepped slider draws no tick marks, like a native stepped SwiftUI slider.
  Set `PrismSliderStyle(showTicks: true)` for one dot per step.
- iOS 26 track configuration lives on the constructor: `neutralValue` (fill
  grows from that value), `enabledMin` and `enabledMax` (input stops there;
  the rest of the track dims), `ticks: [PrismSliderTick(v)]` with
  `snapsToTicks`, and decorative `minimumValueLabel` and `maximumValueLabel`
  widgets, which shorten the track.
- A light haptic plays when accepted input reaches `min` or `max`. Silence it
  with `PrismSliderStyle(haptics: false)`.
- The fill blends into the track ends over the first and last 2%, and the held
  thumb grows without shrinking the track. Both match iOS; they are not bugs
  to work around.

```dart
PrismSlider(
  label: 'Balance',
  value: balance,
  min: -1,
  neutralValue: 0,
  enabledMin: -.8,
  enabledMax: .8,
  ticks: const [PrismSliderTick(0)],
  minimumValueLabel: const Icon(CupertinoIcons.speaker_1_fill),
  maximumValueLabel: const Icon(CupertinoIcons.speaker_3_fill),
  onChanged: (next) => setState(() => balance = next),
)
```

## Segmented control

```dart
PrismSegmentedControl<String>(
  label: 'Appearance',
  selectedValue: appearance,
  onValueChanged: (next) => setState(() => appearance = next),
  children: const {'light': Text('Light'), 'dark': Text('Dark')},
)
```

Map order is display order; use two or more unique keys and a
`selectedValue` among them. Over scrolling content or in a toolbar use the
glass variant, `PrismSegmentedStyle(variant: PrismSegmentedVariant.glass)`,
44 points tall; in a 48-point bar (bottom toolbar, iPhone Duo rail) also set
`trackHeight: 48, thumbHeight: 40`. `sizing: PrismSegmentedSizing.fitLabels`
sizes text and icon segments to the widest label.

## Search field

```dart
PrismSearchField(
  controller: searchController,
  onChanged: filter,
  onSubmitted: submit,
  onCancel: closeSearch,
)
```

- Give it a bounded width. Cancel shows while focused;
  `PrismSearchStyle(cancelVisibility: PrismSearchCancelVisibility.always)`
  keeps it on a search screen of its own so `onCancel` can close the screen.
- Scopes: `scopes: PrismSearchScopes<T>(...)` shows a glass segmented bar
  12 points under the field while search is active. Give the type argument,
  and leave room for the bar in a fixed-height slot.
- Tokens: pass a `PrismSearchController<T>` (a `TextEditingController` that
  also holds `PrismSearchToken`s) as `controller`. `onTokenRemoved` reports
  removals. iOS software keyboards do not report a backspace at the start of
  the text, so do not make backspace the only way to delete a token; the chip's
  Delete action and the clear button also remove tokens.
- `minimized: true` rests as a 48-point toolbar search button that expands into
  the focused field and shrinks back on cancel. Put it in a bounded slot, such
  as `Expanded` with an `Align(alignment: AlignmentDirectional.centerEnd)`.
- Autocomplete: wrap the capsule through `fieldBuilder` (for an
  `OverlayPortal` and `CompositedTransformTarget`), share `groupId` with the
  dropdown's `TapRegion`, and react to `onFocusChange`. `suffixBuilder`
  receives the clear button to keep or replace. `example/lib/main.dart`
  in the package root has a working dropdown.

Here `query` is a `PrismSearchController<Tag>` the State owns and disposes,
and `Scope` is the app's own enum:

```dart
PrismSearchField(
  controller: query,
  scopes: PrismSearchScopes<Scope>(
    label: 'Search in',
    selectedValue: scope,
    onValueChanged: (value) => setState(() => scope = value),
    children: const {Scope.all: Text('All'), Scope.mail: Text('Mail')},
  ),
  onTokenRemoved: (token) => refilter(),
)
```

## Text fields and forms

`PrismTextField` is a glass editor with `placeholder`, `label`,
`obscureText`, `maxLines`/`minLines` (multiline becomes a rounded rectangle),
`maxLength`, `keyboardType`, `autofillHints`, `prefix`, `suffix` and
`PrismTextFieldStyle(showClearButton: true)`.

Forms use inset grouped sections. A `PrismTextField` inside a section drops its
glass and becomes a row. `PrismTextFormField` is a `FormField<String>` that
works with `Form`, `validator` and `onSaved`.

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
      ),
      PrismFormRow(
        label: const Text('Send updates'),
        trailing: PrismSwitch(value: updates, onChanged: setUpdates),
      ),
    ],
  ),
)
```

- `PrismFormRow` takes `leading`, `label`, `child`, `trailing`, `onTap` and
  `error`. A row without `child` is one accessibility element; put several
  independent controls in `child`.
- For long lists use `PrismSliverFormSection(itemCount:, itemBuilder:)` in
  `PrismScaffold.slivers` or a `CustomScrollView`. It builds rows lazily, so
  `Form.validate` only reaches rows on screen; keep fields to validate in a
  `PrismFormSection`.
- Put `PrismColors.of(context).systemGroupedBackground` behind forms, for
  example as the scaffold's `backgroundColor`.

## Colour well

`PrismColorWell` presents the native `UIColorPickerViewController` on iOS.
Do not build a Flutter colour picker for iOS.

```dart
PrismColorWell(
  color: accent,
  title: 'Accent',
  onChanged: (color) => setState(() => accent = color),
  onChangeEnd: saveAccent,
  onFallback: openOwnPicker,
)
```

`onChanged` streams selections, `onChangeEnd` gets the final colour when the
picker closes, `supportsAlpha: false` hides opacity. Off iOS there is no
picker: a tap runs `onFallback`, and without one the well is disabled.

## Tooltip and badges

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

The tooltip listens without taking the tap. Use `PrismTooltip.rich` for custom
content, a `GlobalKey<PrismTooltipState>` to `show` and `hide` it, and
`useRootOverlay: true` when the target sits in chrome hosted by an outer
overlay. Keep `CompositedTransformFollower` out of the path between the
tooltip and its overlay.

Badges go on tabs and toolbar items: `PrismBadge.count(7)`,
`PrismBadge.count(120, overflow: 99)` (draws `99+`), `PrismBadge.text('New')`
or `PrismBadge.dot()`. Pass a localized `semanticLabel` where the default
announcement does not fit.

## Standalone tab bar

Inside a `PrismScaffold`, pass the tab bar to `tabBar:` (see the bars
reference). On its own:

```dart
PrismTabBar(
  selectedIndex: tab,
  onSelected: (next) => setState(() => tab = next),
  tabs: const [
    PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
    PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
  ],
)
```

- At least two tabs and bounded horizontal space. Compact by default;
  `PrismTabBarStyle(sizing: PrismTabBarSizing.fill)` fills the width.
- A standalone tab bar adds no safe-area margins; position it yourself.
- `PrismTabBarStyle(labelBehavior:)` (`always`, `selected`, `never`) hides
  labels visually only; they stay the accessible names.
- `onLongPressed` handles holds; do not add a `GestureDetector` to icons.
- Keep custom tab icons free of `RepaintBoundary`: the moving pill refracts a
  copy of the selected icon, and repaint boundaries inside it are a known
  limitation of that copy.

## Custom controls

Build a custom tappable glass element from `PrismPressable` (from
`primitives.dart`): it supplies activation, focus, keyboard and one labelled
semantics node. `PrismPressable` scales its child on press;
`PrismPressable.glass` instead hands the stretch and glow to the glass inside
it. `PrismSelection` draws the selected-pill backdrop treatment alone; for a
button that looks like it, use `PrismButtonVariant.inset`.
