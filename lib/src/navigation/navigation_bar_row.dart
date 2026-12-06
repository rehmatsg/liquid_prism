import 'dart:math' as math;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_titles.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/navigation/scaffold/chrome_placement.dart';

@internal
final class NavigationBarRow {
  new(
    this._layout, {
    required this.size,
    required this.textDirection,
    required this.placement,
    required double contentLeft,
    required double contentRight,
    required EdgeInsets padding,
    required Rect? corner,
    required this.top,
    required this.controlHeight,
    required this.gutter,
    required this.gap,
  }) : _cornerOnLeft = corner == null ? null : corner.left <= 1,
       centre = (contentLeft + padding.left + contentRight - padding.right) / 2,
       left =
           padding.left +
           (corner != null && corner.left <= 1
               ? math.max(contentLeft, corner.right)
               : contentLeft),
       right =
           (corner != null && corner.left > 1
               ? math.min(contentRight, corner.left)
               : contentRight) -
           padding.right;

  static const edge = 16.0;
  static const titleGutter = 16.0;
  static const controlGap = 12.0;
  static const groupGap = 8.0;
  static const minimumTop = 24.0;
  static const sheetTop = 16.0;

  static double topOf({
    required bool sheet,
    required Rect? corner,
    required EdgeInsets viewPadding,
    required EdgeInsets contentPadding,
  }) =>
      (sheet
          ? sheetTop
          : corner == null
          ? math.max(viewPadding.top, minimumTop)
          : minimumTop) +
      contentPadding.top;

  final MultiChildLayoutDelegate _layout;
  final Size size;
  final bool? _cornerOnLeft;
  final TextDirection textDirection;
  final PrismChromePlacement placement;
  final double left;
  final double right;
  final double centre;
  final double top;
  final double controlHeight;
  final double gutter;
  final double gap;

  late double leadingEnd = left;
  late double trailingStart = right;
  double leadingInset = edge;
  bool _trailing = false;

  bool get _rtl => textDirection == TextDirection.rtl;

  bool get _railOnRight => placement == PrismChromePlacement.rightRail;

  double get _trailingEdge =>
      (placement.isRail && _railOnRight != _rtl) || _cornerOnLeft == _rtl
      ? 0
      : edge;

  double _centred(Size child) =>
      top + math.max<double>(0, (controlHeight - child.height) / 2);

  Rect? trailing(Object id) {
    final child = _layout.layoutChild(id, BoxConstraints.loose(size));
    final x = _rtl
        ? (_trailing ? leadingEnd + groupGap : left + _trailingEdge)
        : (_trailing ? trailingStart - groupGap : right - _trailingEdge) -
              child.width;
    final frame = Offset(x, _centred(child)) & child;
    _layout.positionChild(id, frame.topLeft);
    if (child.isEmpty) return null;
    if (_rtl) {
      leadingEnd = frame.right;
    } else {
      trailingStart = frame.left;
    }
    _trailing = true;
    return frame;
  }

  Rect? leading(Object id) {
    final inset = placement.isRail && _railOnRight == _rtl ? 0.0 : leadingInset;
    final room = _rtl
        ? right - inset - (_trailing ? leadingEnd + gap : left + edge)
        : (_trailing ? trailingStart - gap : right - edge) - left - inset;
    final child = _layout.layoutChild(
      id,
      BoxConstraints.loose(Size(math.max<double>(0, room), size.height)),
    );
    final frame =
        Offset(
          _rtl ? right - inset - child.width : left + inset,
          _centred(child),
        ) &
        child;
    _layout.positionChild(id, frame.topLeft);
    if (child.isEmpty) return null;
    if (_rtl) {
      trailingStart = frame.left;
    } else {
      leadingEnd = frame.right;
    }
    return frame;
  }

  Rect title(
    Object id, {
    required PrismTitleAlignment alignment,
    required double height,
  }) {
    final start = math.max(
      left + gutter,
      leadingEnd + (leadingEnd > left ? gap : 0),
    );
    final end = math.min(
      right - gutter,
      trailingStart - (trailingStart < right ? gap : 0),
    );
    final centeredWidth = math.max<double>(
      0,
      2 * math.min(centre - start, end - centre),
    );
    final child = _layout.layoutChild(
      id,
      BoxConstraints.loose(
        Size(
          alignment == PrismTitleAlignment.center && centeredWidth >= 44
              ? centeredWidth
              : math.max<double>(0, end - start),
          height,
        ),
      ),
    );
    final resolved = prismResolvedTitleAlignment(
      alignment,
      child.width,
      centeredWidth,
    );
    final x = resolved == PrismTitleAlignment.center
        ? (centre - child.width / 2)
              .clamp(start, math.max(start, end - child.width))
              .toDouble()
        : (resolved == PrismTitleAlignment.trailing) != _rtl
        ? end - child.width
        : start;
    final frame = Offset(x, top + (height - child.height) / 2) & child;
    _layout.positionChild(id, frame.topLeft);
    return frame;
  }

  void largeTitle(Object id, double y) {
    _layout.layoutChild(
      id,
      BoxConstraints.tightFor(
        width: math.max<double>(0, right - left - 2 * gutter),
      ),
    );
    _layout.positionChild(id, Offset(left + gutter, y));
  }
}
