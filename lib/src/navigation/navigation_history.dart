import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoRouteTransitionMixin;
import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/prism_page_transitions.dart'
    show PrismRouteTransitionMixin;

/// Each navigator's pages in the order they were first shown, with titles.
@internal
abstract final class PrismNavigationHistory {
  static final Expando<List<_Page>> _pages = Expando('PrismNavigationHistory');

  /// Records the route of [context] and the history [title] it declares.
  ///
  /// A null [title] withdraws the title [context] declared earlier, leaving
  /// titles declared by other widgets on the same page in place.
  static void declare(BuildContext context, String? title) {
    final route = ModalRoute.of(context);
    if (route == null) return;
    final page = _pageOf(route);
    if (page == null) return;
    if (title != null) {
      page
        ..title = title
        ..declarer = WeakReference(context);
    } else if (page.declarer?.target == context) {
      page
        ..title = null
        ..declarer = null;
    }
  }

  /// The titled pages below [route] in its navigator, nearest first.
  static List<({Route<Object?> route, String title})> below(
    Route<Object?> route,
  ) {
    final page = _pageOf(route);
    if (page == null) return const [];
    final pages = _pages[route.navigator!]!;
    return [
      for (final below in pages.take(pages.indexOf(page)).toList().reversed)
        if (below.resolvedTitle case final title?)
          (route: below.route, title: title),
    ];
  }

  static _Page? _pageOf(Route<Object?> route) {
    final navigator = route.navigator;
    if (navigator == null) return null;
    final pages = (_pages[navigator] ??= [])
      ..removeWhere((page) => !page.route.isActive);
    for (final page in pages) {
      if (page.route == route) return page;
    }
    final page = _Page(route);
    pages.add(page);
    return page;
  }
}

final class _Page {
  new(this.route);

  final Route<Object?> route;
  String? title;
  WeakReference<BuildContext>? declarer;

  String? get resolvedTitle {
    final title =
        this.title ??
        switch (route) {
          PrismRouteTransitionMixin(:final title) => title,
          CupertinoRouteTransitionMixin(:final title) => title,
          _ => null,
        };
    return title == null || title.isEmpty ? null : title;
  }
}
