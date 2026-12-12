# Accessibility & localization

Liquid Prism follows iOS accessibility settings automatically so your controls, glass surfaces, and app chrome adapt alongside the system.

## Labels and semantics

- Every interactive control exposes a single labelled semantics node. Set `label` on buttons, toolbar items, switches, sliders, and segmented controls as the action or setting name (for example, `"Add favorite"` or `"Notifications"`).
- Prefer the control's own `label` or `semanticLabel` instead of wrapping Prism controls in `Semantics`, `MergeSemantics`, or `ExcludeSemantics`.
- A `PrismFormRow` without a `child` merges its label with its trailing control into one accessibility element (for example, `"Wi-Fi, switch, on"`). Omit the trailing `PrismSwitch`'s `label` when it repeats the row label; place multiple independent controls inside `child`.
- `PrismButtonRole` (`confirm`, `cancel`, `close`, `destructive`) changes visual styling only; provide a descriptive `label` that states the action.
- `PrismScaffold` and `PrismSliverAppBar` titles are exposed as level-one headings for the VoiceOver headings rotor.
- Give `PrismSlider` a `semanticFormatterCallback` whenever the raw numeric value should be spoken differently (for example, percentages or units).
- Pass a localized `semanticLabel` to `PrismBadge` when the default spoken value does not fit your context.
- For `PrismMenuRegion` wrapping an image or custom icon, ensure the child provides a semantic label.

## System settings Prism follows

| Setting | Default behavior | Override |
| --- | --- | --- |
| Reduce Transparency | Glass surfaces, bars, tab bars, and fields switch to opaque fills with a hairline rim and no backdrop pass; prominent glass becomes its opaque tint; edge blurs keep only their fade. Switches and sliders are unchanged. | `PrismThemeData(reduceTransparency: true / false)`; `null` follows the device |
| Increase Contrast (`MediaQueryData.highContrast`) | Regular glass uses a higher-opacity body; `PrismColors` returns high-contrast blue, green, and tertiary label variants | Override `MediaQueryData.highContrast` in a subtree to preview |
| Reduce Motion (`MediaQueryData.reduceMotion` or `disableAnimations`) | Springs, lift, stretch, bar route flights, and large-title snapping pause; transitions use short cross-fades | None needed |
| On/Off Labels (`MediaQueryData.onOffSwitchLabels`) | `PrismSwitch` renders native bar and ring glyphs beneath the thumb | None needed |
| Liquid Glass (iOS Settings > Appearance) | Glass frost follows the user's clear-to-tinted setting on iOS | Pin with `PrismThemeData(glassTint: ...)` |
| Dynamic Type / text scaling | Labels, titles, capsules, and bar rows scale with `MediaQuery.textScaler` | Avoid clamping text scaling above Prism widgets |
| Right-to-left (RTL) | Layouts, directional shapes (`PrismShape.uneven`), and slider labels mirror automatically | None needed |

You can preview contrast, motion, or on/off label states in an in-app preview by overriding `MediaQuery` above a subtree:

```dart
MediaQuery(
  data: MediaQuery.of(context).copyWith(highContrast: true),
  child: preview,
)
```

## Keyboard and pointer support

- Buttons activate with Space and Enter; sliders step with Left/Right and Up/Down arrow keys; tab bars and segmented controls navigate with arrow keys.
- Touching a `PrismSwitch`, `PrismSlider`, or `PrismSegmentedControl` does not steal focus from an active text field.
- Buttons, switches, sliders, segmented controls, color wells, tappable `PrismTitle`s, and `PrismMenuRegion(child:)` support `focusNode`, `autofocus`, `onFocusChange`, and `mouseCursor`. Pressing Enter or Space on a focused `PrismMenuRegion` opens its menu.

## Localization

Liquid Prism speaks built-in labels and announcements for back/close buttons, search placeholders/buttons, clear/cancel actions, search token deletion, the toolbar overflow `"More"` menu, `"Show menu"`, sidebar toggles, pull-to-refresh announcements, badges, loading buttons, minimized tab bars, and color wells.

Strings resolve in three layers:

1. **Automatic Flutter localizations:** With no extra setup, back, search, clear, cancel, and `"Collapsed"` follow `CupertinoLocalizations`, while close, `"More"`, `"Show menu"`, delete, and badge digit grouping follow `MaterialLocalizations`. Registering `GlobalMaterialLocalizations.delegates` translates all of those automatically.
2. **Per-widget overrides:** Pass explicit strings such as `PrismBackButton(label:)`, `PrismSearchField(placeholder:, clearLabel:, cancelLabel:)`, `PrismTextField(clearLabel:)`, `PrismBadge.dot(semanticLabel:)`, or `PrismScaffold(overflowLabel:, showSidebarLabel:, hideSidebarLabel:, refreshingAnnouncement:)`.
3. **App-wide delegate:** Register a `PrismLocalizationsDelegate` returning a `PrismDefaultLocalizations` subclass so non-overridden strings keep Flutter's translations:

```dart
class FrenchPrismLocalizations extends PrismDefaultLocalizations {
  const FrenchPrismLocalizations([super.cupertino, super.material]);

  @override
  String get moreButtonLabel => 'Plus';

  @override
  String get refreshingAnnouncement => 'Actualisation';
}

PrismLocalizations buildPrismLocalizations(
  Locale locale,
  CupertinoLocalizations? cupertino,
  MaterialLocalizations? material,
) => locale.languageCode == 'fr'
    ? FrenchPrismLocalizations(cupertino, material)
    : PrismDefaultLocalizations(cupertino, material);
```

Register `const PrismLocalizationsDelegate(buildPrismLocalizations)` ahead of `...GlobalMaterialLocalizations.delegates` in your app's `localizationsDelegates`. Keep the builder function top-level or `static` so the delegate remains `const`.

See [Localization, badges, titles & feedback](components/localization_and_haptics.md#spoken-labels-and-localization) for the full list of localizable strings and examples.
