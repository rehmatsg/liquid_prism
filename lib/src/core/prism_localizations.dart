import 'dart:ui' show ColorSpace;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show MaterialLocalizations;

/// Labels and announcements that Prism widgets speak.
///
/// {@category Theming & Styles}
abstract class PrismLocalizations {
  /// Creates localizations; subclass [PrismDefaultLocalizations] to override.
  const new();

  /// Registered localizations, else defaults from Flutter's ambient ones.
  static PrismLocalizations of(BuildContext context) {
    final cupertino = Localizations.of<CupertinoLocalizations>(
      context,
      CupertinoLocalizations,
    );
    final material = Localizations.of<MaterialLocalizations>(
      context,
      MaterialLocalizations,
    );
    return switch (Localizations.of<PrismLocalizations>(
      context,
      PrismLocalizations,
    )) {
      final _PrismLocaleLocalizations loaded => loaded.bind(
        cupertino,
        material,
      ),
      final PrismLocalizations registered => registered,
      null => PrismDefaultLocalizations(cupertino, material),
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
  String get collapsedTabBarValue;

  /// Accessible value of a button while it shows its loading indicator.
  String get loadingButtonValue;

  /// Accessible name of the list of search suggestions.
  String get searchSuggestionsLabel => 'Suggestions';

  /// Accessible name of the action that puts a suggestion in the field.
  String get fillSearchSuggestionButtonLabel => 'Edit search';

  /// Message shown when search suggestions cannot be loaded.
  String get searchSuggestionsFailedMessage => 'Couldn’t load suggestions';

  /// Accessible name of a tip's close button.
  String get closeTipButtonLabel => 'Close';

  /// Name of the button that loads again after a failure.
  String get retryButtonLabel => 'Retry';

  /// Accessible name of a color well that has no title or label.
  String get colorWellLabel;

  /// Accessible value of a color well: its sRGB hex code and any opacity.
  String colorWellValue(Color color);

  /// A count badge's number, shown and announced, written for the locale.
  String formatBadgeCount(int count);
}

/// Prism strings from Flutter's Cupertino or Material ones, else US English.
///
/// {@category Theming & Styles}
class PrismDefaultLocalizations extends PrismLocalizations {
  /// Creates the strings, taking Flutter's from [cupertino] and [material].
  const new([this.cupertino, this.material]);

  /// Flutter's Cupertino strings for the same locale, if any.
  final CupertinoLocalizations? cupertino;

  /// Flutter's Material strings for the same locale, if any.
  final MaterialLocalizations? material;

  @override
  String get backButtonLabel =>
      cupertino?.backButtonLabel ?? material?.backButtonTooltip ?? 'Back';

  @override
  String get closeButtonLabel => material?.closeButtonTooltip ?? 'Close';

  @override
  String get searchFieldPlaceholder =>
      cupertino?.searchTextFieldPlaceholderLabel ??
      material?.searchFieldLabel ??
      'Search';

  @override
  String get searchButtonLabel =>
      cupertino?.searchTextFieldPlaceholderLabel ??
      material?.searchFieldLabel ??
      'Search';

  @override
  String get clearSearchButtonLabel => cupertino?.clearButtonLabel ?? 'Clear';

  @override
  String get cancelSearchButtonLabel =>
      cupertino?.cancelButtonLabel ?? material?.cancelButtonLabel ?? 'Cancel';

  @override
  String get deleteSearchTokenActionLabel =>
      material?.deleteButtonTooltip ?? 'Delete';

  @override
  String get clearTextButtonLabel => cupertino?.clearButtonLabel ?? 'Clear';

  @override
  String get closeTipButtonLabel => material?.closeButtonLabel ?? 'Close';

  @override
  String get moreButtonLabel => material?.moreButtonTooltip ?? 'More';

  @override
  String get showMenuActionLabel => material?.showMenuTooltip ?? 'Show menu';

  @override
  String get showSidebarButtonLabel => 'Show sidebar';

  @override
  String get hideSidebarButtonLabel => 'Hide sidebar';

  @override
  String get refreshingAnnouncement => 'Refreshing';

  @override
  String get newActivityBadgeLabel => 'New activity';

  @override
  String get collapsedTabBarValue =>
      cupertino?.expandedHint ?? material?.expandedHint ?? 'Collapsed';

  @override
  String get loadingButtonValue => 'In progress';

  @override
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

  @override
  String formatBadgeCount(int count) =>
      material?.formatDecimal(count) ?? _commaGrouped(count);

  static String _commaGrouped(int count) {
    final digits = '$count';
    final grouped = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) grouped.write(',');
      grouped.write(digits[i]);
    }
    return grouped.toString();
  }

  @override
  String get colorWellLabel => 'Color';
}

/// Registers app [PrismLocalizations] built per locale with Flutter's strings.
///
/// {@category Theming & Styles}
class PrismLocalizationsDelegate
    extends LocalizationsDelegate<PrismLocalizations> {
  /// Builds strings with [builder] for locales `isSupported` accepts, or all.
  const new(this.builder, {this._isSupported});

  /// Builds the strings for a locale from the ambient Flutter ones, if any.
  final PrismLocalizations Function(
    Locale locale,
    CupertinoLocalizations? cupertino,
    MaterialLocalizations? material,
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
  new(this.locale, this.builder);

  final Locale locale;

  final PrismLocalizations Function(
    Locale,
    CupertinoLocalizations?,
    MaterialLocalizations?,
  )
  builder;

  late final PrismLocalizations _unbound = builder(locale, null, null);

  CupertinoLocalizations? _cupertino;
  MaterialLocalizations? _material;
  PrismLocalizations? _bound;

  PrismLocalizations bind(
    CupertinoLocalizations? cupertino,
    MaterialLocalizations? material,
  ) {
    if (_bound case final bound?
        when identical(cupertino, _cupertino) &&
            identical(material, _material)) {
      return bound;
    }
    _cupertino = cupertino;
    _material = material;
    return _bound = builder(locale, cupertino, material);
  }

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
  String get loadingButtonValue => _unbound.loadingButtonValue;

  @override
  String get searchSuggestionsLabel => _unbound.searchSuggestionsLabel;

  @override
  String get fillSearchSuggestionButtonLabel =>
      _unbound.fillSearchSuggestionButtonLabel;

  @override
  String get searchSuggestionsFailedMessage =>
      _unbound.searchSuggestionsFailedMessage;

  @override
  String get retryButtonLabel => _unbound.retryButtonLabel;

  @override
  String get closeTipButtonLabel => _unbound.closeTipButtonLabel;

  @override
  String get colorWellLabel => _unbound.colorWellLabel;

  @override
  String colorWellValue(Color color) => _unbound.colorWellValue(color);

  @override
  String formatBadgeCount(int count) => _unbound.formatBadgeCount(count);
}
