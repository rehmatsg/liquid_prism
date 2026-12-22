import 'dart:math' as math;

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// Where the tab bar's search field and close button sit across the window.
@internal
class SearchFieldSpans {
  const new({
    required this.window,
    required this.region,
    required this.viewPadding,
    required this.rail,
    required this.rtl,
    required this.occlusions,
    required this.fold,
    this.openMargin = wideMargin,
  });

  static const double loweredGap = 12;
  static const double raisedGap = 8;

  static const double _fillWidth = 600;
  static const double _wideWidth = 700;
  static const double _mediumFraction = .82;
  static const double _wideFraction = .68;
  static const double _raisedMargin = 8;
  static const double _railMargin = 24;
  static const double _narrowMargin = 28;
  static const double wideMargin = 34;
  static const double _loweredMaxWidth = 440;

  /// Below this a bar placed off centre leaves too little of the row's end, and
  /// the group sits in the bar's own row.
  static const double _loweredMinWidth = 300;

  final Size window;

  /// Horizontal room the group may use.
  final ({double left, double right}) region;
  final EdgeInsets viewPadding;

  /// The side the rail is on, or null with a horizontal bar.
  final AxisDirection? rail;
  final bool rtl;

  /// Active regions covered by system UI.
  final List<Rect> occlusions;

  /// The fold crossing the window from top to bottom, with a side on each hand.
  final ({Rect frame, bool active})? fold;

  /// Least distance of a lowered group from a wide window's edge.
  final double openMargin;

  double get _width => region.right - region.left;
  bool get _fills => _width < _fillWidth;

  /// The span above the keyboard.
  ({double left, double right}) raised() {
    if (fold case (:final frame, active: true)) {
      return rtl
          ? (left: math.max(viewPadding.left, _railMargin), right: frame.left)
          : (
              left: frame.right,
              right: window.width - math.max(viewPadding.right, _railMargin),
            );
    }
    var margin = _fills
        ? (rail == null ? _raisedMargin : _railMargin)
        : _width *
              (1 - (_width < _wideWidth ? _mediumFraction : _wideFraction)) /
              2;
    for (final area in occlusions) {
      if (area.center.dy < window.height / 2) continue;
      margin = math.max(
        margin,
        area.center.dx > window.width / 2
            ? region.right - area.left
            : area.right - region.left,
      );
    }
    return _ordered(region.left + margin, region.right - margin);
  }

  /// The span in the rail's bottom row, [top] to [bottom], without a keyboard.
  ({double left, double right}) loweredOnRail(double top, double bottom) {
    final outer = _fills ? _narrowMargin : openMargin;
    var left = region.left + (rail == AxisDirection.left ? _railMargin : outer);
    var right =
        region.right - (rail == AxisDirection.right ? _railMargin : outer);
    if (!_fills) {
      final frame = fold?.frame;
      final toRight = frame == null ? rail == AxisDirection.right : !rtl;
      if (toRight) {
        left = math.max(
          region.right - _width * _wideFraction,
          frame?.right ?? left,
        );
      } else {
        right = math.min(
          region.left + _width * _wideFraction,
          frame?.left ?? right,
        );
      }
    }
    for (final area in occlusions) {
      if (area.bottom <= top || area.top >= bottom) continue;
      if (area.center.dx > window.width / 2) {
        right = math.min(right, area.left);
      } else {
        left = math.max(left, area.right);
      }
    }
    return _ordered(left, right);
  }

  /// How far along the keyboard has carried the group from its lowered span to
  /// its raised one, after rising by [lift].
  ///
  /// It spreads over [_spreadTravel], which is less than any keyboard's rise,
  /// so the group moves sideways as it rises instead of jumping.
  static double spread(double lift) =>
      Curves.easeInOut.transform((lift / _spreadTravel).clamp(0.0, 1.0));

  static const double _spreadTravel = 160;

  /// The span beside the collapsed tab, whose far side is [lead] into [bar],
  /// and whether the group leaves the bar's row for the window's end, where
  /// the tab goes to the window's start.
  ({double left, double right, bool apart}) loweredBesideTab(
    Rect bar, {
    required double lead,
    required double inset,
    required double safeLeft,
    required double safeRight,
    required bool accessory,
  }) {
    final barLeft = bar.left + (rtl ? inset : lead);
    final barRight = bar.right - (rtl ? lead : inset);
    final inBar = (
      left: barLeft,
      right: math.max(barLeft, barRight),
      apart: false,
    );
    if (_fills || accessory) return inBar;
    final left = rtl
        ? math.max(safeLeft, region.left + openMargin)
        : math.max(barLeft, safeRight - _loweredMaxWidth);
    final right = rtl
        ? math.min(barRight, safeLeft + _loweredMaxWidth)
        : math.min(safeRight, region.right - openMargin);
    return right - left < math.min(barRight - barLeft, _loweredMinWidth)
        ? inBar
        : (left: left, right: right, apart: true);
  }

  static ({double left, double right}) _ordered(double left, double right) =>
      (left: left, right: math.max(left, right));
}

/// Tight constraints for the search field and close button, with their [gap].
@internal
class SearchFieldConstraints extends BoxConstraints {
  new(super.size, this.gap) : super.tight();

  final double gap;

  @override
  bool operator ==(Object other) =>
      other is SearchFieldConstraints && gap == other.gap && super == other;

  @override
  int get hashCode => Object.hash(super.hashCode, gap);
}
