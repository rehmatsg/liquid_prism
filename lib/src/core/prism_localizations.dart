import 'dart:ui' show ColorSpace;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/widgets.dart';

/// Labels and announcements that Prism widgets speak.
abstract class PrismLocalizations {
  /// Creates localizations; subclass [PrismDefaultLocalizations] to override.
  const new();

  /// Registered localizations, else defaults from the ambient Cupertino ones.
  static PrismLocalizations of(BuildContext context) {
    final cupertino = Localizations.of<CupertinoLocalizations>(
      context,
      CupertinoLocalizations,
    );
    return switch (Localizations.of<PrismLocalizations>(
      context,
      PrismLocalizations,
    )) {
      final _PrismLocaleLocalizations loaded => loaded.bind(cupertino),
      final PrismLocalizations registered => registered,
      null => PrismDefaultLocalizations(cupertino),
    };
  }

  /// Accessible name of a back button.
  String get backButtonLabel;

  /// Accessible name of a close button.
  String get closeButtonLabel;

  /// Placeholder of an empty search field.
  String get searchFieldPlaceholder;

  /// Accessible name of a minimized search field's button.
  String get searchButtonLabel;

  /// Accessible name of the search field's clear action.
  String get clearSearchButtonLabel;

  /// Accessible name of the search field's cancel action.
  String get cancelSearchButtonLabel;

  /// Accessible name of the action that deletes a search token.
  String get deleteSearchTokenActionLabel;

  /// Accessible name of the text field's clear action.
  String get clearTextButtonLabel;

  /// Accessible name of the toolbar overflow menu.
  String get moreButtonLabel;

  /// Accessible name of the action that opens a control's menu.
  String get showMenuActionLabel;

  /// Accessible name of the control that shows the sidebar.
  String get showSidebarButtonLabel;

  /// Accessible name of the control that hides the sidebar.
  String get hideSidebarButtonLabel;

  /// Announcement made while a pull to refresh runs.
  String get refreshingAnnouncement;

  /// Accessible value of a dot badge.
  String get newActivityBadgeLabel;

  /// Accessible value of a minimized tab bar's tab.
  String get collapsedTabBarValue => 'Collapsed';

  /// Accessible name of a color well that has no title or label.
  String get colorWellLabel;

  /// Accessible value of a color well: its sRGB hex code and any opacity.
  String colorWellValue(Color color) {
    final srgb = color.withValues(colorSpace: ColorSpace.sRGB);
    String hex(double channel) => (channel.clamp(0, 1) * 255)
        .round()
        .toRadixString(16)
        .padLeft(2, '0')
        .toUpperCase();
    final code = '#${hex(srgb.r)}${hex(srgb.g)}${hex(srgb.b)}';
    final opacity = (srgb.a.clamp(0, 1) * 100).round();
    return opacity == 100 ? code : '$code, $opacity% opacity';
  }
}

/// Prism strings from [cupertino] where Flutter has them, else US English.
class PrismDefaultLocalizations extends PrismLocalizations {
  /// Creates the strings, taking Flutter's from [cupertino] when given.
  const new([this.cupertino]);

  /// Flutter's Cupertino strings for the same locale, if any.
  final CupertinoLocalizations? cupertino;

  @override
  String get backButtonLabel => cupertino?.backButtonLabel ?? 'Back';

  @override
  String get closeButtonLabel => 'Close';

  @override
  String get searchFieldPlaceholder =>
      cupertino?.searchTextFieldPlaceholderLabel ?? 'Search';

  @override
  String get searchButtonLabel =>
      cupertino?.searchTextFieldPlaceholderLabel ?? 'Search';

  @override
  String get clearSearchButtonLabel => cupertino?.clearButtonLabel ?? 'Clear';

  @override
  String get cancelSearchButtonLabel =>
      cupertino?.cancelButtonLabel ?? 'Cancel';

  @override
  String get deleteSearchTokenActionLabel => 'Delete';

  @override
  String get clearTextButtonLabel => cupertino?.clearButtonLabel ?? 'Clear';

  @override
  String get moreButtonLabel => 'More';

  @override
  String get showMenuActionLabel => 'Show menu';

  @override
  String get showSidebarButtonLabel => 'Show sidebar';

  @override
  String get hideSidebarButtonLabel => 'Hide sidebar';

  @override
  String get refreshingAnnouncement => 'Refreshing';

  @override
  String get newActivityBadgeLabel => 'New activity';

  @override
  String get colorWellLabel => 'Color';
}

/// Registers app [PrismLocalizations] built per locale with Flutter's strings.
class PrismLocalizationsDelegate
    extends LocalizationsDelegate<PrismLocalizations> {
  /// Builds strings with [builder] for locales `isSupported` accepts, or all.
  const new(this.builder, {this._isSupported});

  /// Builds the strings for a locale from the ambient Cupertino ones, if any.
  final PrismLocalizations Function(
    Locale locale,
    CupertinoLocalizations? cupertino,
  )
  builder;

  final bool Function(Locale locale)? _isSupported;

  @override
  bool isSupported(Locale locale) => _isSupported?.call(locale) ?? true;

  @override
  Future<PrismLocalizations> load(Locale locale) =>
      SynchronousFuture(_PrismLocaleLocalizations(locale, builder));

  @override
  bool shouldReload(PrismLocalizationsDelegate old) =>
      builder != old.builder || _isSupported != old._isSupported;
}

class _PrismLocaleLocalizations extends PrismLocalizations {
  const new(this.locale, this.builder);

  final Locale locale;

  final PrismLocalizations Function(Locale, CupertinoLocalizations?) builder;

  PrismLocalizations bind(CupertinoLocalizations? cupertino) =>
      builder(locale, cupertino);

  PrismLocalizations get _unbound => bind(null);

  @override
  String get backButtonLabel => _unbound.backButtonLabel;

  @override
  String get closeButtonLabel => _unbound.closeButtonLabel;

  @override
  String get searchFieldPlaceholder => _unbound.searchFieldPlaceholder;

  @override
  String get searchButtonLabel => _unbound.searchButtonLabel;

  @override
  String get clearSearchButtonLabel => _unbound.clearSearchButtonLabel;

  @override
  String get cancelSearchButtonLabel => _unbound.cancelSearchButtonLabel;

  @override
  String get deleteSearchTokenActionLabel =>
      _unbound.deleteSearchTokenActionLabel;

  @override
  String get clearTextButtonLabel => _unbound.clearTextButtonLabel;

  @override
  String get moreButtonLabel => _unbound.moreButtonLabel;

  @override
  String get showMenuActionLabel => _unbound.showMenuActionLabel;

  @override
  String get showSidebarButtonLabel => _unbound.showSidebarButtonLabel;

  @override
  String get hideSidebarButtonLabel => _unbound.hideSidebarButtonLabel;

  @override
  String get refreshingAnnouncement => _unbound.refreshingAnnouncement;

  @override
  String get newActivityBadgeLabel => _unbound.newActivityBadgeLabel;

  @override
  String get collapsedTabBarValue => _unbound.collapsedTabBarValue;

  @override
  String get colorWellLabel => _unbound.colorWellLabel;

  @override
  String colorWellValue(Color color) => _unbound.colorWellValue(color);
}
