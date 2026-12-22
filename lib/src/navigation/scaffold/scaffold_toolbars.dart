import 'dart:math' as math;

import 'package:flutter/foundation.dart' show internal, precisionErrorTolerance;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/tab_bar_metrics.dart';
import 'package:liquid_prism/src/navigation/toolbar_back_button.dart';

@internal
abstract final class ScaffoldToolbars {
  static bool canFlyToolbar(List<PrismToolbarContent> content) {
    bool supported(PrismToolbarItem item) =>
        item.child == null && item.surface != PrismToolbarSurface.none;
    return content.every(
      (entry) => switch (entry) {
        PrismToolbarItem() => supported(entry),
        PrismToolbarGroup(:final items) => items.every(supported),
        PrismToolbarSpacer() => true,
      },
    );
  }

  static bool canFlyBottomBar(Widget? bar) => switch (bar) {
    null => true,
    PrismToolbar(:final items?) => canFlyToolbar(items),
    PrismToolbar(:final content) => canFlyToolbar(content),
    _ => false,
  };

  static bool canFlyLeading(Widget? leading) =>
      leading == null || leading is PrismBackButton;

  static ({
    List<PrismToolbarContent> vertical,
    List<PrismToolbarContent> horizontal,
  })
  byAxis(List<PrismToolbarContent> content, {required bool rail}) => rail
      ? prismToolbarSplitByAxis(content)
      : (vertical: content, horizontal: const []);

  /// Folds items until [fits] accepts what [build] makes of them, or there is
  /// nothing left to fold.
  static T _fold<T>(
    List<PrismToolbarContent> content, {
    required T Function(Set<PrismToolbarItem> fold) build,
    required bool Function(T folded) fits,
    required double Function(T folded) length,
  }) {
    final unfolded = build(const {});
    if (fits(unfolded)) return unfolded;
    final fold = Set<PrismToolbarItem>.identity();
    var folded = unfolded;
    for (final item in prismToolbarFoldOrder(content)) {
      fold.add(item);
      folded = build(fold);
      if (fits(folded)) return folded;
    }
    return length(folded) < length(unfolded) ? folded : unfolded;
  }

  /// Folds the rail's [bottom] items, then its top ones, into one overflow
  /// item until both fit above [tabs].
  static ({List<PrismToolbarContent> top, List<PrismToolbarContent> bottom})
  foldRail(
    BuildContext context,
    double height, {
    required List<PrismToolbarContent> Function(
      Set<PrismToolbarItem> fold,
      List<PrismToolbarItem> elsewhere,
    )
    top,
    required List<PrismToolbarContent> bottom,
    required List<PrismToolbarContent> Function(Set<PrismToolbarItem> fold)
    bottomAlone,
    required Widget? tabs,
    required double railGap,
    bool searchCircle = false,
    bool compactHeight = false,
  }) {
    final tabsLength = switch (tabs) {
      PrismTabBar(:final tabs) => _railTabsLength(
        tabs,
        searchCircle,
        compactHeight: compactHeight,
      ),
      _ => 0.0,
    };
    final upper = prismToolbarSplitByAxis(top(const {}, const [])).vertical;
    final bottomItems = prismToolbarFoldOrder(bottom).reversed.toList();
    double length(
      ({List<PrismToolbarContent> top, List<PrismToolbarContent> bottom}) rail,
    ) {
      final parts = [
        railLength(context, rail.top, compactHeight: compactHeight),
        railLength(context, rail.bottom, compactHeight: compactHeight),
        tabsLength,
      ].where((part) => part > 0);
      return parts.fold<double>(0, (sum, part) => sum + part) +
          railGap * math.max(0, parts.length - 1);
    }

    return _fold(
      [...upper, ...bottom],
      build: (fold) => prismToolbarHasContent(upper)
          ? (
              top: prismToolbarSplitByAxis(
                top(fold, [
                  for (final item in bottomItems)
                    if (fold.contains(item)) item,
                ]),
              ).vertical,
              bottom: [for (final entry in bottom) ?_without(entry, fold)],
            )
          : (top: upper, bottom: bottomAlone(fold)),
      fits: (rail) => length(rail) <= height + precisionErrorTolerance,
      length: length,
    );
  }

  static PrismToolbarContent? _without(
    PrismToolbarContent entry,
    Set<PrismToolbarItem> fold,
  ) {
    switch (entry) {
      case PrismToolbarItem():
        return fold.contains(entry) ? null : entry;
      case PrismToolbarGroup(:final items):
        if (!items.any(fold.contains)) return entry;
        final kept = [
          for (final item in items)
            if (!fold.contains(item)) item,
        ];
        return kept.isEmpty
            ? null
            : PrismToolbarGroup(
                key: entry.key,
                style: entry.style,
                placement: entry.placement,
                items: kept,
              );
      case PrismToolbarSpacer():
        return entry;
    }
  }

  /// Folds a horizontal toolbar of [size] into [width].
  static List<PrismToolbarContent> foldRow(
    BuildContext context,
    double width,
    PrismToolbarSize size,
    List<PrismToolbarContent> Function(Set<PrismToolbarItem> fold) folding,
  ) {
    double length(List<PrismToolbarContent> content) =>
        _length(context, content, prismToolbarStyleFor(context, size), false);
    return _fold(
      folding(const {}),
      build: folding,
      fits: (content) => length(content) <= width + precisionErrorTolerance,
      length: length,
    );
  }

  /// Folds the bottom bar's three regions together, from the end of the last.
  static BottomToolbarContent foldBottom(
    BuildContext context,
    double width,
    BottomToolbarContent content, {
    required String label,
    required Widget? icon,
  }) {
    final style = prismToolbarStyleFor(context, PrismToolbarSize.bottom);
    final gap = style.groupSpacing ?? prismToolbarGroupSpacing;
    double length(BottomToolbarContent bar) {
      final leading = _length(context, bar.leading, style, false);
      final center = _length(context, bar.center, style, false);
      final trailing = _length(context, bar.trailing, style, false);
      final sides = [leading, trailing].where((side) => side > 0);
      if (center == 0) {
        return leading + trailing + (sides.length == 2 ? gap : 0);
      }
      return sides.isEmpty
          ? center
          : center + 2 * (math.max(leading, trailing) + gap);
    }

    List<PrismToolbarContent> kept(
      List<PrismToolbarContent> region,
      Set<PrismToolbarItem> fold,
    ) => [for (final entry in region) ?_without(entry, fold)];
    return _fold(
      [...content.leading, ...content.center, ...content.trailing],
      build: (fold) {
        if (fold.isEmpty) return content;
        List<PrismToolbarContent> ending(
          List<PrismToolbarContent> region,
          List<PrismToolbarContent> before,
        ) => prismToolbarOverflow(
          kept(region, fold),
          label: label,
          icon: icon,
          elsewhere: [
            for (final item in prismToolbarFoldOrder([
              ...before,
              ...region,
            ]).reversed)
              if (fold.contains(item)) item,
          ],
        );
        final (:leading, :center, :trailing) = content;
        if (trailing.isNotEmpty) {
          return (
            leading: kept(leading, fold),
            center: kept(center, fold),
            trailing: ending(trailing, [...leading, ...center]),
          );
        }
        return center.isNotEmpty
            ? (
                leading: kept(leading, fold),
                center: ending(center, leading),
                trailing: trailing,
              )
            : (
                leading: ending(leading, const []),
                center: center,
                trailing: trailing,
              );
      },
      fits: (bar) => length(bar) <= width + precisionErrorTolerance,
      length: length,
    );
  }

  static double _railTabsLength(
    List<PrismTab> tabs,
    bool searchCircle, {
    required bool compactHeight,
  }) {
    final prominent = tabs.any((tab) => tab.role == PrismTabRole.prominent);
    final rail = tabs.length - (prominent || searchCircle ? 1 : 0);
    final circle = rail < tabs.length
        ? TabBarMetrics.railProminentGap + (compactHeight ? 44 : 48)
        : 0.0;
    return (compactHeight ? 46.0 : 50.0) * rail + 12 + circle;
  }

  static double rowLength(
    BuildContext context,
    List<PrismToolbarContent> content,
  ) => _length(
    context,
    content,
    prismToolbarStyleFor(context, PrismToolbarSize.navigation),
    false,
  );

  static double railLength(
    BuildContext context,
    List<PrismToolbarContent> content, {
    bool compactHeight = false,
  }) => _length(
    context,
    content,
    prismToolbarStyleFor(
      context,
      PrismToolbarSize.bottom,
      compactRail: compactHeight,
    ),
    true,
  );

  static double _length(
    BuildContext context,
    List<PrismToolbarContent> content,
    PrismToolbarStyle base,
    bool vertical,
  ) {
    var length = 0.0;
    var gap = 0.0;
    for (final entry in prismToolbarSegments(content)) {
      if (entry is PrismToolbarSpacer) {
        length += entry.extent ?? 0;
        gap = 0;
      } else if (entry is PrismToolbarItem) {
        length += gap + (entry.extent ?? prismBottomToolbarHeight);
        gap = base.groupSpacing ?? prismToolbarGroupSpacing;
      } else if (entry is PrismToolbarGroup && entry.items.isNotEmpty) {
        final style = base.merge(entry.style);
        final navigation = style.size == PrismToolbarSize.navigation;
        final height =
            style.height ??
            (navigation
                ? prismNavigationToolbarHeight
                : prismBottomToolbarHeight);
        final inset = style.inset ?? (navigation ? 4.0 : 5.0);
        final spacing = style.spacing ?? (navigation ? 16.0 : 14.0);
        length += gap + inset * 2 + (entry.items.length - 1) * spacing;
        for (final item in entry.items) {
          length += prismToolbarItemExtent(
            context,
            item,
            style,
            lone: entry.items.length == 1,
            height: height,
            inset: inset,
            vertical: vertical,
          );
        }
        gap = base.groupSpacing ?? prismToolbarGroupSpacing;
      }
    }
    return length;
  }
}

@internal
typedef BottomToolbarContent = ({
  List<PrismToolbarContent> leading,
  List<PrismToolbarContent> center,
  List<PrismToolbarContent> trailing,
});

/// The bar's trailing toolbar, which folds what its row has no room for.
@internal
class ScaffoldActions extends StatelessWidget {
  const new({
    super.key,
    required this.toolbarKey,
    required this.size,
    required this.folding,
  });

  final Key toolbarKey;
  final PrismToolbarSize size;
  final List<PrismToolbarContent> Function(Set<PrismToolbarItem> fold) folding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => PrismToolbar(
      key: toolbarKey,
      content: ScaffoldToolbars.foldRow(
        context,
        constraints.maxWidth,
        size,
        folding,
      ),
      style: prismToolbarStyleFor(context, size),
      axis: Axis.horizontal,
    ),
  );
}
