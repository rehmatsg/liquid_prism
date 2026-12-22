import 'dart:math' as math;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_titles.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/navigation/prism_toolbar_style.dart';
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
    this.overhang = EdgeInsets.zero,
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
  static const double groupGap = prismToolbarGroupSpacing;
  static const minimumTop = 24.0;

  /// Top of a rail's row in a window of compact height, whose controls are
  /// smaller around the same centre.
  static const compactRailTop = 26.0;
  static const sheetTop = 16.0;
  static const largeTitleFontSize = 34.0;
  static const largeTitleLineHeight = 38.33;
  static const largeTitleRowPadding = 11.33;
  static const largeSubtitleRowPadding = 6.13;
  static const largeTitleTop = 3.67;
  static const largeTitleTopWithSubtitle = 6.67;
  static const pinnedTitleRevealExtent = 52.0;

  static double gutterOf(
    PrismNavigationBarStyle style,
    PrismSystemChromeData? system, {
    required bool sheet,
  }) =>
      style.gutter ??
      (sheet || system == null ? titleGutter : system.layoutMargins.start);

  static double topOf({
    required bool sheet,
    required Rect? corner,
    required EdgeInsets viewPadding,
    required EdgeInsets contentPadding,
    bool compactRail = false,
  }) =>
      (sheet
          ? sheetTop
          : corner == null
          ? math.max(viewPadding.top, compactRail ? compactRailTop : minimumTop)
          : minimumTop) +
      contentPadding.top;

  /// How far the controls reach past the content at either side.
  final EdgeInsets overhang;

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

  late final double _controlsLeft = left - overhang.left;
  late final double _controlsRight = right + overhang.right;
  late double _leadingEnd = _controlsLeft;
  late double _trailingStart = _controlsRight;
  double _leadingInset = edge;
  bool _trailing = false;

  bool get _rtl => textDirection == TextDirection.rtl;

  bool get _railOnRight => placement == PrismChromePlacement.rightRail;

  double get _trailingEdge =>
      (placement.isRail && _railOnRight != _rtl) || _cornerOnLeft == _rtl
      ? 0
      : edge;

  double _centred(Size child) =>
      top + math.max<double>(0, (controlHeight - child.height) / 2);

  Rect? edgeControl(
    Object id, {
    required bool onRight,
    required double inset,
    required double top,
  }) {
    final child = _layout.layoutChild(id, BoxConstraints.loose(size));
    final frame =
        Offset(
          onRight
              ? _controlsRight - inset - child.width
              : _controlsLeft + inset,
          top,
        ) &
        child;
    _layout.positionChild(id, frame.topLeft);
    if (child.isEmpty) return null;
    if (onRight) {
      _trailingStart = frame.left;
    } else {
      _leadingEnd = frame.right;
    }
    if (onRight != _rtl) {
      _trailing = true;
    } else {
      _leadingInset =
          (onRight
              ? _controlsRight - frame.left
              : frame.right - _controlsLeft) +
          groupGap;
    }
    return frame;
  }

  /// Room a title keeps when the trailing toolbar would take the whole row.
  static const minimumTitle = 24.0;

  /// Lays out a trailing control, which leaves [reserve] free at the start of
  /// the row; without one it takes any width it asks for.
  Rect? trailing(Object id, {double? reserve}) {
    final room = _rtl
        ? _controlsRight -
              edge -
              (_trailing
                  ? _leadingEnd + groupGap
                  : _controlsLeft + _trailingEdge)
        : (_trailing
                  ? _trailingStart - groupGap
                  : _controlsRight - _trailingEdge) -
              _controlsLeft -
              edge;
    final child = _layout.layoutChild(
      id,
      reserve == null
          ? BoxConstraints.loose(size)
          : BoxConstraints.loose(
              Size(math.max<double>(0, room - reserve), size.height),
            ),
    );
    final x = _rtl
        ? (_trailing ? _leadingEnd + groupGap : _controlsLeft + _trailingEdge)
        : (_trailing
                  ? _trailingStart - groupGap
                  : _controlsRight - _trailingEdge) -
              child.width;
    final frame = Offset(x, _centred(child)) & child;
    _layout.positionChild(id, frame.topLeft);
    if (child.isEmpty) return null;
    if (_rtl) {
      _leadingEnd = frame.right;
    } else {
      _trailingStart = frame.left;
    }
    _trailing = true;
    return frame;
  }

  Rect? leading(Object id) {
    final inset = placement.isRail && _railOnRight == _rtl
        ? 0.0
        : _leadingInset;
    final room = _rtl
        ? _controlsRight -
              inset -
              (_trailing ? _leadingEnd + gap : _controlsLeft + edge)
        : (_trailing ? _trailingStart - gap : _controlsRight - edge) -
              _controlsLeft -
              inset;
    final child = _layout.layoutChild(
      id,
      BoxConstraints.loose(Size(math.max<double>(0, room), size.height)),
    );
    final frame =
        Offset(
          _rtl ? _controlsRight - inset - child.width : _controlsLeft + inset,
          _centred(child),
        ) &
        child;
    _layout.positionChild(id, frame.topLeft);
    if (child.isEmpty) return null;
    if (_rtl) {
      _trailingStart = frame.left;
    } else {
      _leadingEnd = frame.right;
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
      _leadingEnd + (_leadingEnd > _controlsLeft ? gap : 0),
    );
    final end = math.min(
      right - gutter,
      _trailingStart - (_trailingStart < _controlsRight ? gap : 0),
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
