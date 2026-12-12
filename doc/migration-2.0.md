# Migrating to Liquid Prism 2.0

Liquid Prism `2.0.0` removes the members deprecated in 1.x, moves the last
visual parameters off a widget constructor into its style, names menu
callbacks the same way everywhere, and hides resolution helpers that were
public by accident. This guide covers every API change from `1.3.0` and every
behaviour change an app sees on upgrade.

## Run `dart fix --apply` first

The package ships data-driven fixes. After raising the constraint to
`liquid_prism: ^2.0.0`, preview and apply them:

```sh
dart fix --dry-run
dart fix --apply
```

They rewrite:

- `destructive: true` on `PrismButton`, `PrismButton.icon` and
  `PrismButton.menu` to `role: PrismButtonRole.destructive`, and drop
  `destructive: false`;
- reads of `onMenuSelected` on a `PrismButton` or `PrismToolbarItem` to
  `onSelected`;
- `width` on `PrismToolbarItem`, `.menu` and `.custom` to `extent`;
- `fallback` on `PrismColorWell` to `onFallback`;
- `chromaticAberration` and `chromaticBand` out of `PrismLensStyle(...)` and
  `PrismLensStyle.copyWith(...)`;
- `PrismPlatform.supportsShaders` to `Prism.isShaderSupported`;
- `PrismEdgeBlur.preload()` to `Prism.initialize()`;
- the `response`/`bounce`, `pressResponse`/`pressBounce` and
  `releaseResponse`/`releaseBounce` pairs of `PrismMotion(...)` to `travel`,
  `press` and `release` springs, and of `PrismMotion.copyWith(...)` when both
  halves of a pair are given.

Whatever the analyzer still reports afterwards is in the tables below, marked
"by hand".

## Buttons, toolbar items and the back button

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `PrismButton(destructive: true, ...)`, also on `.icon` and `.menu` | `PrismButton(role: PrismButtonRole.destructive, ...)` | `dart fix` for a literal `true` or `false`; by hand for any other expression |
| `button.destructive` | `button.role == PrismButtonRole.destructive` | By hand |
| `PrismButton.menu(...).onMenuSelected` | `PrismButton.menu(...).onSelected` | `dart fix`; the constructor's `onSelected:` argument is unchanged |
| `PrismToolbarItem.menu(...).onMenuSelected` | `PrismToolbarItem.menu(...).onSelected` | `dart fix`; the constructor's `onSelected:` argument is unchanged |
| `PrismButton(label: 'More', child: Text('More'), ...)` | `PrismButton(label: 'More', ...)`, or `PrismButton(semanticLabel: 'More', child: ..., ...)` | Optional: `label` may be left out when a `child` and a `semanticLabel` are given |
| `PrismToolbarItem(width: ...)`, also on `.menu` and `.custom`, and `item.width` | `PrismToolbarItem(extent: ...)`, `item.extent` | `dart fix` |
| Reading `button.label` as a `String` | `button.label` is a `String?` | By hand |
| `PrismBackButton(menu: ...)` with actions that carry a `value` | `PrismBackButton(menu: ..., onSelected: ...)` | Optional: values reach `onSelected` |

`PrismButton` still guarantees an accessible name: the default, `.menu` and
`.toggle` constructors assert that a button has a `label`, or a `child` and a
`semanticLabel`; `PrismButton.icon` still requires `label`.

`PrismToolbarItem.prominent` stays. `role: PrismButtonRole.confirm` is what an
action means and gives it the prominent look; `prominent: true` is the look
alone, so `prominent: true, role: PrismButtonRole.destructive` is a prominent
red action.

## Scroll edges

`PrismScrollEdge.fade` keeps `child`, `axis`, `start`, `end` and `style`; its
visual parameters moved into `PrismScrollEdgeStyle`, which gains `extent`,
`endExtent` and `plateau`. They resolve like every other style field: the
local `style`, then the theme's `scrollEdge`, then the native values (a
56-point strip, `sigma` 3, full fade opacity, no plateau).

```dart
// 1.3.0
PrismScrollEdge.fade(
  axis: Axis.horizontal,
  extent: 48,
  sigma: 2,
  color: background,
  child: carousel,
)

// 2.0
PrismScrollEdge.fade(
  axis: Axis.horizontal,
  style: PrismScrollEdgeStyle(extent: 48, sigma: 2, fadeColor: background),
  child: carousel,
)
```

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `PrismScrollEdge.fade(extent: ...)` | `style: PrismScrollEdgeStyle(extent: ...)` | By hand |
| `PrismScrollEdge.fade(endExtent: ...)` | `style: PrismScrollEdgeStyle(endExtent: ...)` | By hand |
| `PrismScrollEdge.fade(sigma: ...)` | `style: PrismScrollEdgeStyle(sigma: ...)` | By hand |
| `PrismScrollEdge.fade(fadeOpacity: ...)` | `style: PrismScrollEdgeStyle(fadeOpacity: ...)` | By hand |
| `PrismScrollEdge.fade(plateau: ...)` | `style: PrismScrollEdgeStyle(plateau: ...)` | By hand |
| `PrismScrollEdge.fade(color: ...)` | `style: PrismScrollEdgeStyle(fadeColor: ...)` | By hand |
| `PrismScrollEdgeStyle.resolve(context, style)` | Internal | By hand: read `PrismTheme.of(context).scrollEdge` and `merge` your style |
| `PrismScrollEdgeStyle.defaultSigma` and the other `default*` constants, `hairlineColor`, `darkHairlineColor`, `hairlineColorFor` | Internal | By hand: leave a style field null to get the native value |

`PrismScrollEdge(progress: ...)` keeps its `color` parameter.

## Titles and the navigation bar

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `title.resolve(context)` on a `PrismTitle` | Removed | By hand: merge `PrismTheme.of(context).navigationBar?.titleCapsule` with `title.style` |
| `PrismTitle.extentOf(...)` | Internal | By hand |
| `PrismTitleStyle.resolvedAvatarSize`, `resolvedAvatarOverlap`, `resolvedLeadingSize`, `resolvedLeadingCornerRadius`, `resolvedLeadingPadding`, `resolvedPadding`, `resolvedMinHeight` | Internal | By hand: read the nullable fields |
| `PrismTitleStyle.padding` is an `EdgeInsets?` | `EdgeInsetsGeometry?`, so `EdgeInsetsDirectional` works | Code that reads it calls `.resolve(Directionality.of(context))` |
| `PrismNavigationBarStyle.titleSpring`, `titleHideSpring` | Internal | Set `revealSpring` or `hideSpring` to change the motion |

`PrismSliverAppBar` keeps `navigationBarStyle` and `scrollEdgeStyle`, the
names `PrismScaffold` uses for the same values.

## Lens styles

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `PrismLensStyle(chromaticAberration: ..., chromaticBand: ...)` | Removed; they had no effect in 1.x. Use `dispersion` | `dart fix` |

## Motion

`PrismMotion` takes `PrismSpring`s like `PrismControlMotion`, and every field
is nullable: null means inherit, then the native motion. It gains `merge`, and
style and theme `merge` combine it field by field.

```dart
// 1.3.0
const PrismMotion(
  response: Duration(milliseconds: 450),
  pressResponse: Duration(milliseconds: 300),
  pressBounce: 0.3,
)

// 2.0
const PrismMotion(
  travel: PrismSpring(response: Duration(milliseconds: 450)),
  press: PrismSpring(response: Duration(milliseconds: 300), bounce: 0.3),
)
```

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `PrismMotion(response: ..., bounce: ...)` | `PrismMotion(travel: PrismSpring(response: ..., bounce: ...))` | `dart fix` |
| `PrismMotion(pressResponse: ..., pressBounce: ...)` | `PrismMotion(press: PrismSpring(...))` | `dart fix`; a missing half gets its 1.3.0 default (290 ms, 0.35) |
| `PrismMotion(releaseResponse: ..., releaseBounce: ...)` | `PrismMotion(release: PrismSpring(...))` | `dart fix`; a missing half gets its 1.3.0 default (390 ms, 0.48) |
| `motion.copyWith(pressResponse: ...)` with one half of a pair | `motion.copyWith(press: PrismSpring(...))` | `dart fix` when both halves are given; by hand otherwise |
| `motion.response`, `bounce`, `pressResponse`, `pressBounce`, `releaseResponse`, `releaseBounce` | `motion.travel`, `press`, `release`, each a `PrismSpring?` | By hand |
| `motion.spring`, `pressSpring`, `releaseSpring` | `motion.travel?.description` and so on; null means the native spring | By hand |
| Reading `motion.pressScale` or `dragProjection` as a `double` | `double?`; null means the native value | By hand |

## Optics

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `PrismOptics(cornerRadius: ...)`, `optics.copyWith(cornerRadius: ...)` | Removed; `PrismShape` owns the contour | By hand: pass `shape: PrismShape.rect(cornerRadius: ...)` beside the `optics`, on the widget, style or theme that set them |
| `optics.cornerRadius` | `shape.radius` | By hand |

A surface given `optics` without a `shape` keeps the 32-point rounded rectangle
it had with the 1.x default radius.

## Capabilities and startup

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `PrismPlatform.supportsShaders` | `Prism.isShaderSupported` | `dart fix` |
| `PrismEdgeBlur.preload()` | `Prism.initialize()` | `dart fix` |

## Themes

`PrismThemeData.merge` takes a nullable argument, as every `Prism*Style.merge`
does; `theme.merge(null)` returns `theme`. Existing calls need no change.

## Testing

Tests that reached into `package:liquid_prism/src/` or stubbed Prism's method
channels by name move to `package:liquid_prism/testing.dart`. See the
[testing guide](testing.md).

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `PrismMenuEngine.instance.resetForTests()` (from `lib/src`) | `PrismTesting.reset()` | By hand |
| `PrismMenuEngine.debugTargetPlatformOverride = TargetPlatform.iOS` | `PrismTesting.setMenuPlatform(PrismFakeMenuPlatform())` | By hand |
| `PrismMenuEngine.debugTargetPlatformOverride = TargetPlatform.android` | `PrismTesting.setMenuPlatform(PrismFakeMenuPlatform(nativeMenus: false))` | By hand |
| A mock handler on `liquid_prism/menus` that records `show` | `PrismFakeMenuPlatform.presented`, `select(title)` and `dismiss()` | By hand |
| A mock handler on `liquid_prism/system_chrome` | `PrismTesting.setSystemChrome(...)` and `PrismTesting.setIOSVersion(...)` | By hand |
| `prismMenus.debugSelect(id)` | `PrismTesting.selectMenuAction(id)` | By hand |

Call `PrismTesting.ensureInitialized()` in `flutter_test_config.dart` before
`LeakTesting.enable()`, so leak tracking ignores Prism's app-lifetime
notifiers.

## Menus

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `menu.toMap()`, `PrismMenuEvent.fromMap(...)`, `PrismSystemChromeData.fromMap(...)` | No replacement; the channel format is internal | By hand |
| An exhaustive `switch` over `PrismMenuIcon` | Add a `PrismMenuIconData` case | By hand |
| `PrismMenuSfSymbol('trash')` drawn as a dot off iOS | `PrismMenuSfSymbol('trash', fallback: icon)` to keep an icon off iOS; without one no icon is drawn | By hand |

`prismMenus.isPresented` and `prismMenus.dismiss()` cover the Flutter fallback
menu as well as the native one.

## Localization and badges

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| A class that `implements PrismLocalizations` | Add `colorWellLabel`, `collapsedTabBarValue`, `colorWellValue`, `loadingButtonValue` and `formatBadgeCount`; a subclass of `PrismDefaultLocalizations` needs none of them | By hand |
| `PrismDefaultLocalizations(cupertino)` | `PrismDefaultLocalizations(cupertino, material)` | By hand |
| `badge.text` | `PrismLocalizations.of(context).formatBadgeCount(count)` | By hand |

## Color well

`PrismColorWell` takes at least 44 by 44 points of layout around its 28 point
swatch, and is disabled off iOS unless it has an `onFallback`. To keep the 1.x
box, wrap it in a `SizedBox`; the hit area shrinks with it.

| 1.3.0 | 2.0 | Migration |
| --- | --- | --- |
| `PrismColorWell(fallback: ...)`, `well.fallback` | `PrismColorWell(onFallback: ...)`, `well.onFallback` | `dart fix` |

## iOS toolchain

Building for iOS needs Xcode 16 or later: the plugin compiles in the Swift 6
language mode. `LiquidPrismPlugin` is main-actor isolated, so Swift code that
calls `LiquidPrismPlugin.register(with:)` directly calls it from the main
actor, as an app delegate does. The generated plugin registrant needs no
change.

## Behaviour changes since 1.3.0

Each change lists how to keep the 1.3.0 behaviour where there is a way.

### Scaffold background and status bar

- `PrismScaffold` is opaque by default: without a `backgroundColor` it paints
  `PrismColors.systemBackground`, so the previous route no longer shows
  through during a push or behind a sheet, and its scroll edges fade toward
  that colour. To keep a page transparent, for example over a wallpaper, pass
  `backgroundColor: const Color(0x00000000)` or set
  `PrismScaffoldStyle(backgroundColor: Color(0x00000000))` in the theme's
  `scaffold`.
- The outermost `PrismScaffold` sets the status bar style from
  `PrismTheme.brightnessOf`. If the app sets it itself, add
  `PrismScaffoldStyle(setsSystemOverlayStyle: false)`, or pass the style it
  wants as `systemOverlayStyle`.

### Scaffold insets and viewPadding

- `PrismScaffold(slivers:)` removes the insets it applies (top and bottom bars,
  the side rail, and a consumed keyboard) from its slivers' `MediaQuery`, as
  `SliverSafeArea` does, so nested scroll views inside slivers no longer pad
  themselves twice. A `PrismSliverEdgeToEdge` sliver still sees the side insets
  it does not apply. Code inside `slivers:` that read `MediaQuery.paddingOf` to
  clear the bars or rail now reads zero; stop adding those insets again, or
  read `PrismScaffold.chromeInsetsOf(context)` if a sliver needs the applied
  insets (bars, rail, safe area, and consumed keyboard).
- A `PrismScaffold` body's `MediaQuery.viewPadding` now includes the bars the
  scaffold covers, not only `padding`, so `viewPadding` is never smaller than
  `padding` and `SafeArea(maintainBottomViewPadding: true)` clears a tab bar.
  Code that checked `padding.bottom > viewPadding.bottom` to detect a bottom
  bar now always sees `false`; compare with
  `PrismScaffold.contentInsetsOf(context)`, which still reports the physical
  safe insets (and the side rail).

### Toolbar and button label colours

- Regular glass `PrismButton` labels and icons default to the label colour
  (black in light appearance, white in dark) instead of the accent tint.
  Destructive buttons stay red and prominent buttons stay white on the accent.
  To keep accent labels, set `PrismButtonStyle(foregroundColor: ...)` on the
  button or in the theme's `button`.
- Regular buttons and toolbar icons, including `PrismBackButton`, no longer
  take the theme's `foregroundColor`. Move the colour to
  `PrismThemeData(button: PrismButtonStyle(foregroundColor: ...))` or
  `PrismThemeData(toolbar: PrismToolbarStyle(foregroundColor: ...))`.

### Spacing and margins

- Separate toolbar groups and standalone items sit 12 points apart instead of
  8, and a `trailing` bar widget sits 12 points from the toolbar. Set
  `PrismToolbarStyle(groupSpacing: 8)` to keep the old spacing.
- On iPhone a tab bar wide enough to reach its margins keeps 21 points from
  the window's sides (6 points wider than before), and bottom toolbar edge
  groups move 4 points inward. An explicit `PrismScaffoldStyle.tabBarMargin`
  is unchanged.
- On iOS a `PrismScaffold` `bottomBar`, and a bottom toolbar without a tab bar,
  rest 28 points above the window's bottom edge and 10 above the keyboard,
  7 and 10 points higher than before. An explicit
  `PrismScaffoldStyle.bottomBarMargin.bottom` is unchanged.
- A `PrismFormRow` without a `child` keeps 12 points between its label and
  trailing control, so long labels get 12 more points before they wrap.

### Toolbar route flights and the back button

- Bar items fly between `PrismScaffold` pages on every ordinary push and pop
  between opaque `PageRoute`s of a navigator with a `HeroController`: trailing
  capsules and the iPhone Duo rail stay in place and morph, the leading
  capsule and Back button stay at the leading edge, and bottom toolbar items
  stay in place. To keep a page's toolbars sliding with the page, wrap the
  page in `HeroMode(enabled: false)`.
- Items whose glyph is a custom widget fly too, and so does a Close button.
  A custom glyph counts as the same glyph on two pages when its type and key
  match, or, without a key, when its type matches on the same item. Key custom
  glyphs by what they show, so a glyph that changes on one item swaps instead
  of switching halfway through the flight.
- During an interactive back swipe the bar items follow the native held
  motion instead of the whole swipe, and finish their morph after release.
- Under Reduce Motion bar items no longer slide with their page; they stay in
  place and cross-fade, and a capsule that changes width springs to it without
  bulging.
- In apps that give their routes a Cupertino `title`, holding the back button
  opens a menu of the earlier pages, and VoiceOver gets a "Show menu" action.
  Set `PrismToolbarStyle(showsBackHistory: false)` in the theme's `toolbar` to
  turn it off.

### Accessibility settings

- Glass follows Reduce Transparency: while it is on, glass controls and bars
  render as an opaque fill with a hairline rim, and edge blurs keep their
  fades without blurring. Set `PrismThemeData(reduceTransparency: false)` to
  keep glass regardless of the setting.
- Glass and `PrismColors` follow Increase Contrast
  (`MediaQueryData.highContrast`): more opaque glass and the high-contrast
  blue, green and tertiary label.
- A `PrismFormRow` without a `child` is one accessibility element that reads
  the label with the trailing control's state. If its trailing `PrismSwitch`
  also sets `label` to the same text, remove it, or the name is read twice.

### Titles and bars on foldables and sidebars

- On the folded iPhone Duo bar titles sit 20 points from the leading edge
  instead of 16, and a centred title has 4 points less room on each side. An
  explicit `PrismNavigationBarStyle.gutter` still wins.
- The iPhone Duo bar is a 48-point control row plus a 10-point frame, so its
  default `PrismNavigationBarStyle.controlRowHeight` is 48 and
  `contentSpacing` 10. An explicit `controlRowHeight: 58` there now makes a
  68-point bar; use 48.
- With a rail, and on a landscape iPhone, the scaffold's scroll edges and the
  hard hairline reach the window's sides.
- A leading-aligned title beside the Show sidebar button starts 12 points
  after it instead of 20.
- The Show sidebar button sits at the top of the bar rather than centred in
  the control row, the Hide sidebar button follows a top `contentPadding` or a
  corner status bar, and the sidebar's last row rests above the home
  indicator.

### Search field

- A search field's text, placeholder and clear button fade with its glass
  under `PrismVisibility` or `PrismPresence` instead of staying fully opaque.

### Localized strings

- Prism's spoken labels follow the app locale: the back label, search
  placeholder, and the clear and cancel actions come from Flutter's
  `CupertinoLocalizations`.
- The English clear actions read "Clear" instead of "Clear search" and
  "Clear text", and the search cancel action reads "Cancel" instead of
  "Cancel search". Pass `clearLabel` or `cancelLabel`, or override them in a
  `PrismDefaultLocalizations` subclass, to keep the old wording.
- `PrismSearchField.placeholder`, `clearLabel` and `cancelLabel`,
  `PrismTextField.clearLabel` and `PrismBadge.semanticLabel` are nullable, and
  null means the `PrismLocalizations` string. Only code that reads them as a
  non-null `String` needs a change.

### Glass inside layers

- Glass inside `Opacity`, `FadeTransition`, `ShaderMask`, `ColorFiltered`,
  `ImageFiltered`, `BackdropFilter`, saveLayer clips, or a `Transform` with a
  `filterQuality` draws a flat tinted face instead of disappearing or drawing
  garbage. Fade glass with `PrismVisibility` to keep the real material.

### Motion

- A local `PrismMotion` merges over the theme's field by field instead of
  replacing it: `PrismButtonStyle(motion: PrismMotion(pressScale: 1.05))`
  keeps the springs set in `PrismThemeData.motion`. Set every field locally to
  keep the 1.3.0 result.
- A `PrismMotion` field set to its 1.3.0 default value counts as an override.
  `PrismMotion(pressScale: 1.1126)` holds glass buttons at that scale instead
  of the size-adaptive native growth; leave the field null for native motion.

### Scroll fades

- `PrismScrollEdge.fade` takes `sigma`, `fadeColor` and `fadeOpacity` from the
  theme's `scrollEdge` when its own style leaves them null, as the bars' scroll
  edges always did. An app that themes `scrollEdge` and wants its fades
  unchanged sets them on the fade's own `style`, for example
  `PrismScrollEdgeStyle(sigma: 3, fadeOpacity: 1)`.
