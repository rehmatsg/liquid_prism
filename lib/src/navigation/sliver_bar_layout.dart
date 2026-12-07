import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_row.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';

@internal
enum Slot { edge, leading, actions, trailing, title, largeTitle, accessory }

@internal
class SliverBarLayout extends MultiChildLayoutDelegate {
  new({
    required this.textDirection,
    required this.placement,
    required this.corner,
    required this.sidePadding,
    required this.titleAlignment,
    required this.insets,
    required this.top,
    required this.safeTop,
    required this.controlRow,
    required this.barRow,
    required this.largeRow,
    required this.lead,
    required this.largeTitleTop,
    required this.shrink,
    required this.accessoryHeight,
    required this.gutter,
    required this.gap,
    required this.edgeFrame,
    required this.edgeInset,
  });
  final TextDirection textDirection;
  final PrismChromePlacement placement;
  final Rect? corner;
  final EdgeInsets sidePadding;
  final PrismTitleAlignment titleAlignment;
  final EdgeInsets insets;
  final double top;
  final double controlRow;
  final double barRow;
  final double largeRow;
  final double shrink;
  final double accessoryHeight;
  final double gutter;
  final double gap;

  final double safeTop;

  final double lead;
  final double largeTitleTop;

  final double edgeFrame;

  final double edgeInset;

  @override
  void performLayout(Size size) {
    final largeHeight = math.max<double>(0, lead + largeRow - shrink);
    final row = NavigationBarRow(
      this,
      size: size,
      textDirection: textDirection,
      placement: placement,
      contentLeft: sidePadding.left,
      contentRight: size.width - sidePadding.right,
      padding: insets,
      corner: corner,
      top: top,
      controlHeight: controlRow,
      gutter: gutter,
      gap: gap,
    );

    if (hasChild(Slot.edge)) {
      layoutChild(
        Slot.edge,
        BoxConstraints.tight(
          Size(
            size.width,
            math.max<double>(
              0,
              (accessoryHeight > 0
                      ? math.max(safeTop, top + barRow + largeHeight)
                      : top + barRow + largeHeight) +
                  accessoryHeight +
                  edgeFrame -
                  edgeInset -
                  (accessoryHeight == 0 ? math.min(lead, largeHeight) : 0),
            ),
          ),
        ),
      );
      positionChild(Slot.edge, Offset.zero);
    }
    if (hasChild(Slot.actions)) row.trailing(Slot.actions);
    if (hasChild(Slot.trailing)) row.trailing(Slot.trailing);
    if (hasChild(Slot.leading)) row.leading(Slot.leading);
    if (hasChild(Slot.title)) {
      row.title(Slot.title, alignment: titleAlignment, height: barRow);
    }
    if (hasChild(Slot.largeTitle)) {
      row.largeTitle(
        Slot.largeTitle,
        top + barRow + lead + largeTitleTop - shrink,
      );
    }
    if (hasChild(Slot.accessory)) {
      layoutChild(
        Slot.accessory,
        BoxConstraints.tightFor(width: size.width, height: accessoryHeight),
      );
      positionChild(
        Slot.accessory,
        Offset(0, math.max(safeTop, top + barRow + largeHeight)),
      );
    }
  }

  @override
  bool shouldRelayout(SliverBarLayout old) =>
      old.textDirection != textDirection ||
      old.placement != placement ||
      old.corner != corner ||
      old.sidePadding != sidePadding ||
      old.titleAlignment != titleAlignment ||
      old.insets != insets ||
      old.top != top ||
      old.safeTop != safeTop ||
      old.controlRow != controlRow ||
      old.barRow != barRow ||
      old.largeRow != largeRow ||
      old.lead != lead ||
      old.largeTitleTop != largeTitleTop ||
      old.shrink != shrink ||
      old.accessoryHeight != accessoryHeight ||
      old.gutter != gutter ||
      old.gap != gap ||
      old.edgeFrame != edgeFrame ||
      old.edgeInset != edgeInset;
}
