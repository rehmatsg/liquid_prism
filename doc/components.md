# Component guide

Import `package:liquid_prism/liquid_prism.dart`, `package:material_ui/material_ui.dart`
and `package:cupertino_ui/cupertino_ui.dart` for the examples below.
Also import `package:liquid_prism/primitives.dart` for examples using
`PrismEdgeBlur`, `PrismEdgeBlurStrip`, `PrismEdgeFade` or
`PrismSystemChrome`.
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
| `search` | `PrismSearchStyle` | `PrismSearchField`, also in `PrismSearchBar`, `PrismTabBarSearch` | `style:` |
| `searchSuggestions` | `PrismSearchSuggestionsStyle` | `PrismSearchSuggestions` | `style:` |
| `textField` | `PrismTextFieldStyle` | `PrismTextField` | `style:` |
| `form` | `PrismFormStyle` | `PrismFormSection`, `PrismSliverFormSection`, `PrismFormRow` | `style:` |
| `toast` | `PrismToastStyle` | `PrismToast` | `style:` |
| `tooltip` | `PrismTooltipStyle` | `PrismTooltip` | `style:` |
| `tip` | `PrismTipStyle` | `PrismTipAnchor`, `PrismTipCard`, `PrismTipPresentation` | `style:` |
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

## Topics

| Guide | Covers |
| --- | --- |
| [Toasts](components/toasts.md) | Messages, progress and inline actions |
| [Surfaces & scroll edge effects](components/surfaces.md) | Surfaces, Scroll edge effects |
| [Controls & menus](components/controls.md) | Buttons, Switches, Sliders, Segmented controls, Color wells, Tooltips, Tips, Native menus |
| [Navigation, tab bars & scrolling pages](components/navigation.md) | Tab bars, Scrolling pages, Sliver app bar |
| [Forms, text fields & search](components/forms_and_search.md) | Search, Text fields, Forms |
| [Adaptive chrome, toolbars & transitions](components/chrome_and_transitions.md) | Adaptive layout, Toolbar composition, Platform and fold state, Chrome layout overrides |
| [Localization, badges, titles & feedback](components/localization_and_haptics.md) | Tab actions, feedback, badges and navigation titles, Spoken labels and localization |

## Related guides

- [Theming & customization](customization.md)
- [Style reference](style_reference.md)
- [Motion & lenses](motion_and_lenses.md)
- [Native iOS menus](native_menus.md)
- [Accessibility & localization](accessibility.md)
- [Troubleshooting & verification](troubleshooting.md)
- [Testing](testing.md)
- [Rendering & performance](rendering.md)
- [Platform integration](platform_integration.md)
