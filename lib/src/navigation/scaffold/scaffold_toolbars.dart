import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_content.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
import 'package:liquid_prism/src/navigation/tab_bar_metrics.dart';
import 'package:liquid_prism/src/navigation/toolbar_back_button.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

@internal
abstract final class ScaffoldToolbars {
  static bool canFlyToolbar(List<PrismToolbarContent> content) {
    bool supported(PrismToolbarItem item) =>
        item.child == null &&
        item.badge == null &&
        item.surface != PrismToolbarSurface.none &&
        (item.icon == null || item.icon is Icon);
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

  static bool canFlyLeading(BuildContext context, Widget? leading) {
    if (leading == null) return true;
    if (leading is! PrismBackButton) return false;
    if (leading.icon case final icon?) return icon is Icon;
    if (leading.close) return false;
    final back = (PrismTheme.of(context).toolbar ?? const PrismToolbarStyle())
        .merge(leading.style)
        .backIcon;
    return back == null || back is Icon;
  }

  static ({
    List<PrismToolbarContent> vertical,
    List<PrismToolbarContent> horizontal,
  })
  byAxis(List<PrismToolbarContent> content, {required bool rail}) => rail
      ? prismToolbarSplitByAxis(content)
      : (vertical: content, horizontal: const []);

  static List<PrismToolbarContent> foldRail(
    BuildContext context,
    double height,
    List<PrismToolbarContent> Function(Set<PrismToolbarItem> fold) folding, {
    required Widget? tabs,
    required double railGap,
    bool searchCircle = false,
  }) {
    List<PrismToolbarContent> rail(Set<PrismToolbarItem> fold) =>
        prismToolbarSplitByAxis(folding(fold)).vertical;
    final unfolded = rail(const {});
    if (_fitsRail(
      context,
      height,
      unfolded,
      tabs: tabs,
      railGap: railGap,
      searchCircle: searchCircle,
    )) {
      return unfolded;
    }
    final fold = Set<PrismToolbarItem>.identity();
    var folded = unfolded;
    for (final item in prismToolbarFoldOrder(unfolded)) {
      fold.add(item);
      folded = rail(fold);
      if (_fitsRail(
        context,
        height,
        folded,
        tabs: tabs,
        railGap: railGap,
        searchCircle: searchCircle,
      )) {
        return folded;
      }
    }
    return railLength(context, folded) < railLength(context, unfolded)
        ? folded
        : unfolded;
  }

  static bool _fitsRail(
    BuildContext context,
    double height,
    List<PrismToolbarContent> content, {
    required Widget? tabs,
    required double railGap,
    required bool searchCircle,
  }) {
    final tabsLength = switch (tabs) {
      PrismTabBar(:final tabs) => _railTabsLength(tabs, searchCircle),
      _ => 0.0,
    };
    return railLength(context, content) + railGap + tabsLength <= height;
  }

  static double _railTabsLength(List<PrismTab> tabs, bool searchCircle) {
    final prominent = tabs.any((tab) => tab.role == PrismTabRole.prominent);
    final rail = tabs.length - (prominent || searchCircle ? 1 : 0);
    final circle = rail < tabs.length
        ? TabBarMetrics.railProminentGap + 48
        : 0.0;
    return 50.0 * rail + 12 + circle;
  }

  static double railLength(
    BuildContext context,
    List<PrismToolbarContent> content,
  ) {
    final theme = PrismTheme.of(context).toolbar ?? const PrismToolbarStyle();
    var length = 0.0;
    var gap = 0.0;
    for (final entry in prismToolbarSegments(content)) {
      if (entry is PrismToolbarSpacer) {
        length += entry.extent ?? 0;
        gap = 0;
      } else if (entry is PrismToolbarItem) {
        length += gap + (entry.width ?? 48);
        gap = theme.groupSpacing ?? prismToolbarGroupSpacing;
      } else if (entry is PrismToolbarGroup && entry.items.isNotEmpty) {
        final style = theme.merge(entry.style);
        final extent = style.height ?? 48;
        final inset = style.inset ?? 5;
        length +=
            gap + inset * 2 + (entry.items.length - 1) * (style.spacing ?? 14);
        for (final item in entry.items) {
          length += prismToolbarItemExtent(
            context,
            item,
            style,
            lone: entry.items.length == 1,
            height: extent,
            inset: inset,
            vertical: true,
          );
        }
        gap = theme.groupSpacing ?? prismToolbarGroupSpacing;
      }
    }
    return length;
  }
}
