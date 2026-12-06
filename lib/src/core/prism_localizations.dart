import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:flutter/widgets.dart';

/// Labels and announcements that Prism widgets speak.
abstract class PrismLocalizations {
  /// Creates localizations; subclass [PrismDefaultLocalizations] to override.
  const new();

  /// Registered localizations, else Flutter's Cupertino strings with English.
  static PrismLocalizations of(BuildContext context) =>
      Localizations.of<PrismLocalizations>(context, PrismLocalizations) ??
      switch (Localizations.of<CupertinoLocalizations>(
        context,
        CupertinoLocalizations,
      )) {
        final cupertino? => _CupertinoPrismLocalizations(cupertino),
        null => const PrismDefaultLocalizations(),
      };

  /// Accessible name of a back button.
  String get backButtonLabel;

  /// Accessible name of a close button.
  String get closeButtonLabel;

  /// Placeholder of an empty search field.
  String get searchFieldPlaceholder;

  /// Accessible name of the search field's clear action.
  String get clearSearchButtonLabel;

  /// Accessible name of the search field's cancel action.
  String get cancelSearchButtonLabel;

  /// Accessible name of the text field's clear action.
  String get clearTextButtonLabel;

  /// Accessible name of the toolbar overflow menu.
  String get moreButtonLabel;

  /// Accessible name of the control that shows the sidebar.
  String get showSidebarButtonLabel;

  /// Accessible name of the control that hides the sidebar.
  String get hideSidebarButtonLabel;

  /// Announcement made while a pull to refresh runs.
  String get refreshingAnnouncement;

  /// Accessible value of a dot badge.
  String get newActivityBadgeLabel;
}

/// US English Prism strings, worded as Flutter's Cupertino defaults.
class PrismDefaultLocalizations extends PrismLocalizations {
  /// Creates the English strings.
  const new();

  @override
  String get backButtonLabel => 'Back';

  @override
  String get closeButtonLabel => 'Close';

  @override
  String get searchFieldPlaceholder => 'Search';

  @override
  String get clearSearchButtonLabel => 'Clear';

  @override
  String get cancelSearchButtonLabel => 'Cancel';

  @override
  String get clearTextButtonLabel => 'Clear';

  @override
  String get moreButtonLabel => 'More';

  @override
  String get showSidebarButtonLabel => 'Show sidebar';

  @override
  String get hideSidebarButtonLabel => 'Hide sidebar';

  @override
  String get refreshingAnnouncement => 'Refreshing';

  @override
  String get newActivityBadgeLabel => 'New activity';
}

final class _CupertinoPrismLocalizations extends PrismDefaultLocalizations {
  const new(this.cupertino);

  final CupertinoLocalizations cupertino;

  @override
  String get backButtonLabel => cupertino.backButtonLabel;

  @override
  String get searchFieldPlaceholder =>
      cupertino.searchTextFieldPlaceholderLabel;

  @override
  String get clearSearchButtonLabel => cupertino.clearButtonLabel;

  @override
  String get cancelSearchButtonLabel => cupertino.cancelButtonLabel;

  @override
  String get clearTextButtonLabel => cupertino.clearButtonLabel;
}
