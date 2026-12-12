# Accessibility and localization

Prism follows the iOS accessibility settings on its own. The app's job is to
supply good labels and not fight those behaviours.

## Labels and semantics

- Every tap target is one labelled semantics node. `label` on buttons,
  toolbar items, switches, sliders and segmented controls is the spoken name;
  write it as the action or setting ("Add favorite", "Notifications").
- Do not wrap controls in `Semantics`, `MergeSemantics` or
  `ExcludeSemantics` to fix a label; set the control's `label` or
  `semanticLabel`.
- A `PrismFormRow` without `child` reads its label with the trailing
  control's state ("Wi-Fi, switch, on"). Leave that switch's own `label`
  unset.
- Button roles (`confirm`, `cancel`, `close`, `destructive`) change the look
  only; the label must say what happens.
- Scaffold titles are level-one headings. A `PrismMenuRegion` child that is an
  image needs a semantic label.
- Give `PrismSlider` a `semanticFormatterCallback` when the raw number is not
  what a person should hear.
- `PrismBadge` announces its full value; pass a localized `semanticLabel`.

## System settings Prism follows

| Setting | What happens | Override |
| --- | --- | --- |
| Reduce Transparency | Glass, bars, the tab bar and fields become opaque fills with a hairline rim and no backdrop pass; prominent glass becomes its opaque tint; edge blurs keep only their fade. Switches and sliders are unchanged. | `PrismThemeData(reduceTransparency: true or false)`; null follows the device |
| Increase Contrast (`MediaQueryData.highContrast`) | Glass becomes more opaque; `PrismColors` returns high-contrast blue, green and tertiary label | Override `MediaQuery` to preview |
| Reduce Motion (`MediaQueryData.reduceMotion`, `disableAnimations`) | Springs, lift, stretch, glass flights and large-title snapping stop; transitions become short fades | none needed |
| On/Off Labels (`MediaQueryData.onOffSwitchLabels`) | `PrismSwitch` shows the native bar and ring glyphs | none needed |
| Liquid Glass (Settings, Appearance) | Glass frost follows the chosen clear or tinted level | `PrismThemeData(glassTint:)` |
| Text size | Labels, titles and capsules grow; bars grow their rows | do not clamp text scaling for Prism widgets |
| Right-to-left | Layouts, shapes with leading/trailing corners and slider labels mirror | none needed |

Opaque glass in a screenshot or test is usually Reduce Transparency, not a
renderer fault. `PrismSystemChrome.reduceTransparency` (from
`primitives.dart`) reports the device value.

To let people preview these in an in-app settings screen, override
`MediaQuery` above the subtree:

```dart
MediaQuery(
  data: MediaQuery.of(context).copyWith(highContrast: true),
  child: preview,
)
```

Keyboard: buttons activate with Space and Enter, sliders step with the arrow
keys, tab bars and segmented controls move with the arrows. Touching a switch,
slider or segmented control does not steal focus from a text field. Buttons,
switches, sliders, segmented controls, color wells, tappable titles and
`PrismMenuRegion(child:)` take `focusNode`, `autofocus`, `onFocusChange` and
`mouseCursor`; Enter on a focused menu region opens its menu.

## Localization

Prism speaks a few strings of its own: back and close buttons, the search
placeholder and button, clear and cancel, the search token Delete action, the
overflow "More" menu, "Show menu", the sidebar toggles, the refresh
announcement, a dot badge, a count badge's number, a loading button's busy
value, a minimized tab bar's "Collapsed" value and the colour well's value.
They resolve in three levels:

1. With no setup, back, search, clear, cancel and "Collapsed" come from
   Flutter's `CupertinoLocalizations`; close, "More", "Show menu", Delete and
   badge digit grouping come from `MaterialLocalizations`. Registering
   `GlobalMaterialLocalizations.delegates` translates all of them. The rest
   are English, and badge counts group with commas without Material
   localizations.
2. A widget parameter overrides one string: `PrismBackButton(label:)`,
   `PrismSearchField(placeholder:, clearLabel:, cancelLabel:)`,
   `PrismTextField(clearLabel:)`, `PrismBadge.dot(semanticLabel:)`, and
   `PrismScaffold(overflowLabel:, showSidebarLabel:, hideSidebarLabel:,
   refreshingAnnouncement:)`.
3. App-wide: register a `PrismLocalizationsDelegate`. Its builder receives the
   locale and the app's `CupertinoLocalizations` and `MaterialLocalizations`;
   return a `PrismDefaultLocalizations` subclass built with those Flutter
   strings, so the labels you do not override keep Flutter's translations.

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
```

Add `const PrismLocalizationsDelegate(prismStrings)` before
`...GlobalMaterialLocalizations.delegates` in the app's
`localizationsDelegates`. Keep the builder a top-level or static function so
the delegate stays `const`; a new builder reloads the strings. If the
installed package has no `PrismLocalizationsDelegate`, write a
`LocalizationsDelegate<PrismLocalizations>` by hand: load the locale's
`CupertinoLocalizations` in `load` and pass it to the subclass. On a package
version before 2.0 the builder and `PrismDefaultLocalizations` take only the
Cupertino strings.

`PrismLocalizations.of(context)` returns the strings
in effect. Read the abstract class in the package's
`lib/src/core/prism_localizations.dart` for the full list of getters.
