import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/controls/prism_search_controller.dart';
import 'package:liquid_prism/src/controls/prism_search_state.dart';
import 'package:liquid_prism/src/controls/prism_search_suggestions_style.dart';
import 'package:liquid_prism/src/controls/search_suggestions_panel.dart';

/// A trailing button in a suggestion's row.
///
/// {@category Controls}
@immutable
class PrismSearchSuggestionAction with Diagnosticable {
  /// Creates a button that runs [onPressed] and leaves the row alone.
  const new({
    required this.icon,
    required this.label,
    required VoidCallback this.onPressed,
  });

  /// Creates a button that puts the row's text in the field without searching.
  const new fill({
    this.icon = const Icon(CupertinoIcons.arrow_up_left),
    this.label,
  }) : onPressed = null;

  /// Glyph of the button.
  final Widget icon;

  /// Accessible name; null uses the localized name of the fill action.
  final String? label;

  /// Called on tap; null fills the field.
  final VoidCallback? onPressed;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Widget>('icon', icon))
      ..add(StringProperty('label', label, defaultValue: null))
      ..add(
        ObjectFlagProperty<VoidCallback>(
          'onPressed',
          onPressed,
          ifNull: 'fills',
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchSuggestionAction &&
          other.icon == icon &&
          other.label == label &&
          other.onPressed == onPressed;

  @override
  int get hashCode => Object.hash(icon, label, onPressed);
}

/// The row a suggestion shows and what choosing it does.
///
/// {@category Controls}
@immutable
class PrismSearchSuggestion with Diagnosticable {
  /// Creates a row titled [title].
  const new({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.completion,
    this.token,
    this.onPressed,
  });

  /// Main text.
  final String title;

  /// Smaller text under the title.
  final String? subtitle;

  /// Widget before the text, such as an [Icon] or an image.
  final Widget? leading;

  /// Button at the row's end.
  final PrismSearchSuggestionAction? trailing;

  /// Text the field takes when the row is chosen; null uses [title].
  final String? completion;

  /// Token the field takes instead of text; needs a [PrismSearchController].
  final PrismSearchToken<Object>? token;

  /// Replaces what choosing the row does; the field stays as it is.
  final VoidCallback? onPressed;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('title', title))
      ..add(StringProperty('subtitle', subtitle, defaultValue: null))
      ..add(DiagnosticsProperty<Widget>('leading', leading, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismSearchSuggestionAction>(
          'trailing',
          trailing,
          defaultValue: null,
        ),
      )
      ..add(StringProperty('completion', completion, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismSearchToken<Object>>(
          'token',
          token,
          defaultValue: null,
        ),
      )
      ..add(ObjectFlagProperty<VoidCallback>.has('onPressed', onPressed));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchSuggestion &&
          other.title == title &&
          other.subtitle == subtitle &&
          other.leading == leading &&
          other.trailing == trailing &&
          other.completion == completion &&
          other.token == token &&
          other.onPressed == onPressed;

  @override
  int get hashCode => Object.hash(
    title,
    subtitle,
    leading,
    trailing,
    completion,
    token,
    onPressed,
  );
}

/// What a page of suggestions is loaded for.
///
/// {@category Controls}
@immutable
class PrismSearchSuggestionsRequest with Diagnosticable {
  /// Creates a request for [query].
  const new({required this.query, this.tokens = const [], this.cursor});

  /// Trimmed text of the field; empty before anything is typed.
  final String query;

  /// Tokens of the field's [PrismSearchController], if it has one.
  final List<PrismSearchToken<Object>> tokens;

  /// The previous page's [PrismSearchSuggestionsPage.next]; null for the first.
  final Object? cursor;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(StringProperty('query', query))
      ..add(IterableProperty<PrismSearchToken<Object>>('tokens', tokens))
      ..add(DiagnosticsProperty<Object>('cursor', cursor, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchSuggestionsRequest &&
          other.query == query &&
          listEquals(other.tokens, tokens) &&
          other.cursor == cursor;

  @override
  int get hashCode => Object.hash(query, Object.hashAll(tokens), cursor);
}

/// Suggestions loaded for one [PrismSearchSuggestionsRequest].
///
/// {@category Controls}
@immutable
class PrismSearchSuggestionsPage<T extends Object> with Diagnosticable {
  /// Creates a page; [next] continues the list, and null or a page without
  /// items ends it.
  const new(this.items, {this.next});

  /// Suggestions in display order.
  final List<T> items;

  /// Cursor passed to the request for the following page, such as its number.
  final Object? next;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<T>('items', items))
      ..add(DiagnosticsProperty<Object>('next', next, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchSuggestionsPage<T> &&
          listEquals(other.items, items) &&
          other.next == next;

  @override
  int get hashCode => Object.hash(Object.hashAll(items), next);
}

/// Loads a page of suggestions.
///
/// {@category Controls}
typedef PrismSearchSuggestionsLoader<T extends Object> =
    FutureOr<PrismSearchSuggestionsPage<T>> Function(
      PrismSearchSuggestionsRequest request,
    );

/// Builds the panel of [PrismSearchSuggestions.custom]; null hides it.
///
/// {@category Controls}
typedef PrismSearchSuggestionsBuilder = Widget? Function(
  BuildContext context,
  PrismSearchState search,
);

/// Suggestions floating beside a search field while it is edited.
///
/// The panel opens above or below the field, wherever there is more room, and
/// follows it as the keyboard moves. Choosing a row puts its text in the field,
/// submits it and calls [onSelected].
///
/// ```dart
/// PrismTabBarSearch(
///   suggestions: PrismSearchSuggestions<City>.load(
///     load: (request) async {
///       final page = await api.cities(request.query, page: request.cursor);
///       return PrismSearchSuggestionsPage(page.cities, next: page.next);
///     },
///     itemBuilder: (context, city) => PrismSearchSuggestion(
///       title: city.name,
///       subtitle: city.country,
///       leading: const Icon(CupertinoIcons.location),
///       trailing: const PrismSearchSuggestionAction.fill(),
///     ),
///   ),
/// )
/// ```
///
/// {@category Controls}
@immutable
class PrismSearchSuggestions<T extends Object> with Diagnosticable {
  /// Shows [items] the app already has or loads itself.
  ///
  /// Without an [itemBuilder] the items are strings or
  /// [PrismSearchSuggestion]s.
  const new({
    required List<T> this.items,
    this.itemBuilder,
    this.rowBuilder,
    this.isLoading = false,
    this.error,
    this.onRetry,
    this.onLoadMore,
    this.onSelected,
    this.submits = true,
    this.header,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.style,
  }) : load = null,
       refresh = null,
       debounce = Duration.zero,
       builder = null,
       glass = true;

  /// Loads suggestions for the field's text, page by page.
  ///
  /// [load] runs when the field is focused, with an empty query if it has no
  /// text, and after each pause in typing of [debounce]. Answers the user has
  /// typed past are dropped, and earlier suggestions stay until new ones come.
  const new load({
    required PrismSearchSuggestionsLoader<T> this.load,
    this.debounce = defaultDebounce,
    this.refresh,
    this.itemBuilder,
    this.rowBuilder,
    this.onSelected,
    this.submits = true,
    this.header,
    this.loadingBuilder,
    this.emptyBuilder,
    this.errorBuilder,
    this.style,
  }) : items = null,
       isLoading = false,
       error = null,
       onRetry = null,
       onLoadMore = null,
       builder = null,
       glass = true;

  /// Shows any widget in the panel, or without a panel if [glass] is false.
  ///
  /// It is given the field's width and the height there is room for, and shows
  /// while the field is edited unless [builder] returns null.
  const new custom({
    required PrismSearchSuggestionsBuilder this.builder,
    this.glass = true,
    this.style,
  }) : items = null,
       load = null,
       refresh = null,
       debounce = Duration.zero,
       itemBuilder = null,
       rowBuilder = null,
       isLoading = false,
       error = null,
       onRetry = null,
       onLoadMore = null,
       onSelected = null,
       submits = true,
       header = null,
       loadingBuilder = null,
       emptyBuilder = null,
       errorBuilder = null;

  /// Pause in typing that starts a load: a word is one request, not one per
  /// letter.
  static const Duration defaultDebounce = Duration(milliseconds: 300);

  /// Suggestions in display order, best first.
  final List<T>? items;

  /// Loads a page of suggestions.
  final PrismSearchSuggestionsLoader<T>? load;

  /// Pause in typing before [load] runs.
  final Duration debounce;

  /// Loads again for the same text when it notifies, for example after the
  /// user removes a recent search; the rows stay until the answer comes.
  final Listenable? refresh;

  /// Describes the row of an item.
  final PrismSearchSuggestion Function(BuildContext context, T item)?
  itemBuilder;

  /// Replaces the content of an item's row.
  ///
  /// The row still selects on tap. Items that are not strings also need an
  /// [itemBuilder] to put text in the field; without one only [onSelected] is
  /// called.
  final Widget Function(BuildContext context, T item)? rowBuilder;

  /// Whether the app is loading [items].
  final bool isLoading;

  /// Why the app could not load [items]; shows the error row.
  final Object? error;

  /// Called by the error row's button; null hides the button.
  final VoidCallback? onRetry;

  /// Called as the end of [items] nears; null when there are no more.
  final VoidCallback? onLoadMore;

  /// Called after a row is chosen.
  final ValueChanged<T>? onSelected;

  /// Whether choosing a row searches at once and dismisses the keyboard;
  /// otherwise it only fills the field.
  final bool submits;

  /// Widget that scrolls above the rows, such as a title.
  final Widget? header;

  /// Replaces the placeholder rows of a first load.
  final WidgetBuilder? loadingBuilder;

  /// Shown when there are no suggestions; null hides the panel then.
  final WidgetBuilder? emptyBuilder;

  /// Replaces the row shown when loading fails.
  final Widget Function(
    BuildContext context,
    Object error,
    VoidCallback? retry,
  )?
  errorBuilder;

  /// Builds a custom panel.
  final PrismSearchSuggestionsBuilder? builder;

  /// Whether a custom panel has a glass background.
  final bool glass;

  /// Visual overrides merged over the suggestions theme.
  final PrismSearchSuggestionsStyle? style;

  /// Builds the panel with the item type this was created with.
  @internal
  Widget panel(SearchSuggestionsHost host, {VoidCallback? onGone}) =>
      SearchSuggestionsPanel<T>(suggestions: this, host: host, onGone: onGone);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IterableProperty<T>('items', items, defaultValue: null))
      ..add(
        ObjectFlagProperty<PrismSearchSuggestionsLoader<T>>.has('load', load),
      )
      ..add(DiagnosticsProperty<Duration>('debounce', debounce))
      ..add(
        DiagnosticsProperty<Listenable>('refresh', refresh, defaultValue: null),
      )
      ..add(ObjectFlagProperty<Function>.has('itemBuilder', itemBuilder))
      ..add(ObjectFlagProperty<Function>.has('rowBuilder', rowBuilder))
      ..add(FlagProperty('isLoading', value: isLoading, ifTrue: 'loading'))
      ..add(DiagnosticsProperty<Object>('error', error, defaultValue: null))
      ..add(ObjectFlagProperty<VoidCallback>.has('onRetry', onRetry))
      ..add(ObjectFlagProperty<VoidCallback>.has('onLoadMore', onLoadMore))
      ..add(ObjectFlagProperty<ValueChanged<T>>.has('onSelected', onSelected))
      ..add(FlagProperty('submits', value: submits, ifFalse: 'fills only'))
      ..add(DiagnosticsProperty<Widget>('header', header, defaultValue: null))
      ..add(
        ObjectFlagProperty<WidgetBuilder>.has('loadingBuilder', loadingBuilder),
      )
      ..add(ObjectFlagProperty<WidgetBuilder>.has('emptyBuilder', emptyBuilder))
      ..add(ObjectFlagProperty<Function>.has('errorBuilder', errorBuilder))
      ..add(FlagProperty('glass', value: glass, ifFalse: 'no glass'))
      ..add(
        ObjectFlagProperty<PrismSearchSuggestionsBuilder>.has(
          'builder',
          builder,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSearchSuggestionsStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismSearchSuggestions<T> &&
          listEquals(other.items, items) &&
          other.load == load &&
          other.debounce == debounce &&
          other.refresh == refresh &&
          other.itemBuilder == itemBuilder &&
          other.rowBuilder == rowBuilder &&
          other.isLoading == isLoading &&
          other.error == error &&
          other.onRetry == onRetry &&
          other.onLoadMore == onLoadMore &&
          other.onSelected == onSelected &&
          other.submits == submits &&
          other.header == header &&
          other.loadingBuilder == loadingBuilder &&
          other.emptyBuilder == emptyBuilder &&
          other.errorBuilder == errorBuilder &&
          other.builder == builder &&
          other.glass == glass &&
          other.style == style;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(items ?? const []),
    load,
    debounce,
    refresh,
    itemBuilder,
    rowBuilder,
    isLoading,
    error,
    onRetry,
    onLoadMore,
    onSelected,
    submits,
    header,
    loadingBuilder,
    emptyBuilder,
    errorBuilder,
    builder,
    glass,
    style,
  );
}
