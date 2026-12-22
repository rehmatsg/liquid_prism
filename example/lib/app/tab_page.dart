import 'package:flutter/widgets.dart';
import 'package:liquid_prism/liquid_prism.dart';

/// What a top-level tab hands the shell, which turns it into the tab's
/// `PrismScaffold`.
@immutable
class TabPage {
  /// Describes a tab's bar and body.
  const new({
    required this.title,
    required this.body,
    this.largeTitle = true,
    this.toolbar = const [],
    this.search,
    this.onRefresh,
    this.scrollEdge = true,
  });

  /// The title in the bar.
  final Widget title;

  /// The tab's content; a scroll view pads itself by `MediaQuery.padding`.
  final Widget body;

  /// Whether the title starts large and collapses into the bar on scroll.
  final bool largeTitle;

  /// Actions in the bar.
  final List<PrismToolbarContent> toolbar;

  /// The search bar under the title.
  final PrismSearchBar? search;

  /// Pull to refresh, when the tab supports it.
  final Future<void> Function()? onRefresh;

  /// Whether content softens under the bars.
  final bool scrollEdge;
}
