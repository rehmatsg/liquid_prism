# Localization, badges, titles & feedback

Tab reselection, haptics, badges, navigation titles, and spoken labels / localization. See the [component guide index](../components.md) for imports and theme/style precedence.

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
bottom viewInset is consumed. `PrismTextField`, `PrismTextFormField`, and
`PrismSearchField` add the scaffold's applied bottom inset to their
`scrollPadding` automatically so the caret stays above the bottom bar and
keyboard; app-built `TextField` or `CupertinoTextField` widgets inside the
scaffold should add `PrismScaffold.chromeInsetsOf(context).bottom` to their
`scrollPadding.bottom`. Set `resizeToAvoidBottomInset: false` to delegate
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
