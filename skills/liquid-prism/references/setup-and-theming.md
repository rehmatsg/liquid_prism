# Setup and theming

## Requirements and platforms

- Flutter 3.50+ and Dart 3.14+. Check the package's `pubspec.yaml`
  `environment` for the installed version's floor.
- Glass renders with Impeller shader filters wherever Impeller runs: iOS,
  Android (Impeller is the default from API 29) and desktop.
  `Prism.isShaderSupported` is false on other renderers (web, Android with
  Impeller off), and glass falls back to a frosted blur there. Only iOS and
  Android are built in CI and supported; web and desktop run but are not
  tested.
- Native popup menus need iOS 17.4+; elsewhere a Material popup menu stands in. The
  colour well's picker, the device Liquid Glass setting, Reduce Transparency
  tracking and system chrome reports are iOS only.
- The iOS plugin reads two private UIKit values at run time. For what they
  are and what happens without them, read `doc/platform_integration.md` in
  the installed package.

## Imports

- `package:liquid_prism/liquid_prism.dart`: every widget, style, theme, menu
  and enum an app normally needs, including `PrismOptics`, `PrismLensStyle`
  and `PrismVerticalBarBehavior`. If the installed version's barrel does not
  list them, import them from `primitives.dart`.
- `package:liquid_prism/primitives.dart`: `PrismPressable`, `PrismSelection`,
  `PrismEdgeBlur`, `PrismEdgeBlurStrip`, `PrismEdgeFade`, `PrismFadeCurve`,
  `PrismPresence`, `PrismSystemChrome` and `PrismTabReselection`.
- On Flutter 3.50, Cupertino and Material widgets come from
  `package:cupertino_ui/cupertino_ui.dart` and
  `package:material_ui/material_ui.dart`; `package:flutter/cupertino.dart` and
  `package:flutter/material.dart` are deprecated. Follow whichever the app
  already uses.

## Start-up and app wiring

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(const MyApp());
}
```

`Prism.initialize()` loads the shaders and turns on HDR rim lighting on
supported iOS displays; `Prism.initialize(enableHDR: false)` keeps SDR. Glass
built before the shaders load draws without its optical pass, so skipping the
call shows up as flat glass on the first frames.

Put one `PrismTheme` near the root, for example in the app's `builder`, so
every route and dialog inherits it. `PrismSystemChrome` (from
`primitives.dart`) is optional: it makes Flutter dialogs and sheets avoid an
active fold on the iPhone Duo and exposes what UIKit reports about bars and
safe regions.

```dart
CupertinoApp(
  builder: (context, child) => PrismTheme(
    data: const PrismThemeData(tint: Color(0xFF6155F5)),
    child: PrismSystemChrome(child: child!),
  ),
  home: const HomePage(),
)
```

A `MaterialApp` works the same way. Prism widgets need no `Material` or
`Scaffold` ancestor; keep one only for Material widgets that require it.

## Resolution order

Each value resolves as: the widget's own `style` field, then the nearest
`PrismThemeData` component style, then the native default.

- Null means inherit. Explicit `false`, `0`, zero insets, transparent colours
  and `PrismGlass.identity` are real choices and win.
- Nested `PrismTheme`s merge non-null fields, nested styles field by field.
  `PrismTheme(inherit: false, ...)` starts again from package defaults.
- `copyWith(field: null)` keeps an existing override. To remove one, build a
  new style. `PrismThemeData.copyWith` replaces a component style;
  `merge` combines it.
- The `variant` and `size` arguments on `PrismButton`, and `size` on
  `PrismToolbar`, beat the same fields in the style.
- `PrismOptics` packets replace as a whole; they do not merge.

| Component | Local `style:` | `PrismThemeData` field |
| --- | --- | --- |
| Button | `PrismButtonStyle` | `button` |
| Switch | `PrismSwitchStyle` | `switchStyle` |
| Slider | `PrismSliderStyle` | `slider` |
| Segmented control | `PrismSegmentedStyle` | `segmentedControl` |
| Tab bar | `PrismTabBarStyle` | `tabBar` |
| Toolbar, back button | `PrismToolbarStyle` | `toolbar` |
| Search field | `PrismSearchStyle` | `search` |
| Text field | `PrismTextFieldStyle` | `textField` |
| Form sections and rows | `PrismFormStyle` | `form` |
| Tooltip | `PrismTooltipStyle` | `tooltip` |
| Colour well | `PrismColorWellStyle` | `colorWell` |
| Scaffold docks, background, status bar | `PrismScaffoldStyle` | `scaffold` |
| Navigation bar titles and minimization | `navigationBarStyle:` `PrismNavigationBarStyle` | `navigationBar` |
| `PrismTitle` capsule | `PrismTitleStyle` | `navigationBar.titleCapsule` |
| Scroll edges | `scrollEdgeStyle:` `PrismScrollEdgeStyle` | `scrollEdge` |
| `PrismVisibility` transitions | `PrismTransitionStyle` | `transition` |
| Lifted lenses (thumbs, pills) | the style's `lens` | `lens` |
| Small-control springs | the style's `motion` (`PrismControlMotion`) | `controlMotion` |

```dart
const appTheme = PrismThemeData(
  tint: Color(0xFF6155F5),
  textStyle: TextStyle(fontFamily: 'Inter'),
  button: PrismButtonStyle(minimumSize: Size(88, 48)),
  slider: PrismSliderStyle(trackHeight: 8),
  toolbar: PrismToolbarStyle(foregroundColor: Color(0xFF6155F5)),
);
```

## Brightness, colour and type

- Brightness comes from `PrismTheme.brightnessOf(context)`: a `PrismTheme`
  `brightness`, else the `CupertinoTheme` or `MaterialApp` theme, else the
  platform. Set Prism's `brightness` only when glass must differ from the app.
- `PrismColors.of(context)` is the iOS palette for the current appearance:
  `label`, `systemBackground`, `systemGroupedBackground`, `blue`, `red` and the
  rest. Use it rather than hard-coded light and dark values.
- Any colour in a Prism style or theme may be a `CupertinoDynamicColor` such as
  `CupertinoColors.systemBlue`; Prism resolves it for brightness, Increase
  Contrast and elevation.
- Theme `tint` is the accent: prominent buttons, switch and slider fills,
  cursors, the selected tab. Theme `foregroundColor` replaces the accent only
  on accent-coloured labels and icons (the selected tab, sidebar icons).
- Regular glass buttons, toolbar icons and segmented labels use the label
  colour (black or white), as on iOS. To colour them, set
  `PrismButtonStyle.foregroundColor`, `PrismToolbarStyle.foregroundColor` or a
  toolbar item's `foregroundColor`, not the theme's `foregroundColor`.
- Labels use native iOS metrics, then the app font (from the Cupertino or
  Material text theme), then `PrismThemeData.textStyle`, then the component
  style. They ignore the ambient `DefaultTextStyle`.

## Glass material and the device setting

`PrismGlass.regular` is the default material, `PrismGlass.clear` is more
transparent, `PrismGlass.identity` draws only the child. `.tint(color)` tints
it and `.interactive()` adds press feedback. Set `glass`, `blur`,
`refraction`, `shadow` or `shape` in `PrismThemeData` to change every surface.

iOS 27 lets people choose how clear or tinted Liquid Glass is. Prism follows
that setting with no code, so the app matches the rest of the phone. Pin it
only when the design needs one look everywhere:

```dart
PrismTheme(
  data: const PrismThemeData(glassTint: 0.5),
  child: page,
)
```

`glassTint` is 0 (clearest) to 1 (most tinted); null follows the device, and
platforms without the setting render at 0.5. An explicit `blur` or `optics`
on a surface stops that surface following it. Increase Contrast takes
precedence over `glassTint`. Read the device's value with
`PrismSystemChrome.deviceGlassTintAmount` (a `ValueListenable<double?>` from
`primitives.dart`) to match the app's own surfaces.

## Frosted rendering

`PrismThemeData(renderMode: PrismRenderMode.frosted)`, or
`PrismSurface(renderMode: ...)`, draws glass as a tinted backdrop blur with a
hairline rim and shadow, without refraction, dispersion or rim lighting. Use it
where the optical pass is too expensive, such as low-end Android GPUs, and
profile both modes on the target device: frosted surfaces do not share a
`PrismGroup`'s captures. `PrismRenderMode.auto` or null keeps the optical
shader. `reduceTransparency: true` removes the backdrop pass entirely and wins
over `frosted`; see the accessibility reference.

## Haptics and motion

- Controls play native iOS haptics. Silence one control with
  `haptics: false` in its style (`PrismSwitchStyle`, `PrismSliderStyle`,
  `PrismTabBarStyle`).
- Route all package haptics through the app's own feedback setting with a
  theme hook. It receives a `PrismHapticEvent` with `component` and `kind`; a
  nested hook replaces an outer one. With a hook set, the hook plays (or
  drops) every event; without one, Prism plays native feedback.
  `PrismHapticKind` gains values over time, so give an exhaustive `switch`
  over it a default path or review it on upgrade.

```dart
PrismThemeData(
  haptics: PrismHaptics((context, event) => appHaptics.play(event)),
)
```

  `appHaptics` stands for the app's own feedback service, which checks the
  user's setting before playing. `PrismHaptics` compares its callback by
  identity, so build the theme data once (a field or a top-level constant
  with a function tear-off), not in `build`; a fresh closure on every build
  makes every Prism widget below rebuild.

- `PrismMotion` (buttons, toolbars, tab travel) and `PrismControlMotion`
  (switch, slider, segmented) override springs. Defaults follow iOS, and
  Reduce Motion is honoured automatically; do not add app-side spring or
  timing changes to match iOS.
