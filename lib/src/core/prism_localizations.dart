import 'dart:ui' show ColorSpace;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter/widgets.dart';

/// Labels and announcements that Prism widgets speak.
abstract class PrismLocalizations {
  /// Creates localizations; subclass [PrismDefaultLocalizations] to override.
  const new();

  /// Registered localizations, else defaults from the ambient Cupertino ones.
  static PrismLocalizations of(BuildContext context) =>
      Localizations.of<PrismLocalizations>(context, PrismLocalizations) ??
      PrismDefaultLocalizations(
        Localizations.of<CupertinoLocalizations>(
          context,
          CupertinoLocalizations,
        ),
      );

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
}
