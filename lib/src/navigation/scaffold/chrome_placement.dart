import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';

/// System-adaptive bottom or side-rail chrome placement.
///
/// {@category Navigation & Chrome}
enum PrismChromePlacement {
  /// Places chrome along the bottom edge.
  bottom,

  /// Places chrome in a left side rail.
  leftRail,

  /// Places chrome in a right side rail.
  rightRail;

  /// Whether chrome occupies a vertical side rail.
  bool get isRail => this != bottom;

  /// Resolves rail placement from asymmetric safe-area insets.
  static PrismChromePlacement resolve(
    EdgeInsets viewPadding, {
    double railInset = 48,
  }) {
    final difference = viewPadding.right - viewPadding.left;
    if (difference >= railInset) return rightRail;
    if (-difference >= railInset) return leftRail;
    return bottom;
  }
}

@internal
PrismChromePlacement prismSystemChromePlacement(
  EdgeInsets padding,
  PrismSystemChromeData? system,
) => switch (system) {
  null => PrismChromePlacement.resolve(padding),
  PrismSystemChromeData(hasVerticalBar: false) => PrismChromePlacement.bottom,
  PrismSystemChromeData(verticalBarEdge: AxisDirection.left) =>
    PrismChromePlacement.leftRail,
  _ => PrismChromePlacement.rightRail,
};

@internal
bool prismSheetClearsRail({
  required double sheetWidth,
  required double windowWidth,
  required EdgeInsets viewPadding,
}) {
  final rail = math.max(viewPadding.left, viewPadding.right);
  return rail > 0 &&
      sheetWidth.isFinite &&
      sheetWidth <= windowWidth - 2 * rail + precisionErrorTolerance;
}

@internal
Rect? prismTopChromeCorner(Size size, Iterable<Rect> occlusions) {
  for (final region in occlusions) {
    final touchesTop = region.top <= 1;
    final corner = region.left <= 1 || (size.width - region.right).abs() <= 1;
    if (touchesTop && corner && region.width < size.width / 2) {
      return region;
    }
  }
  return null;
}

/// The active fold that crosses the window from side to side.
@internal
Rect? prismLevelFold(Iterable<PrismReservedRegion> divisions) {
  for (final PrismReservedRegion(:frame, :active) in divisions) {
    if (active && frame.width > frame.height) return frame;
  }
  return null;
}

/// Whether a window of [size] has the compact height of a landscape phone,
/// where native bars are shorter.
@internal
bool prismCompactHeight(Size size, PrismSystemChromeData? system) =>
    switch (system?.verticalSizeClass) {
      PrismSizeClass.compact => true,
      PrismSizeClass.regular => false,
      null => size.height < 500 && size.width > size.height,
    };

/// The fold that crosses a window of [size] from top to bottom, if the window
/// has room on both sides of it.
@internal
({Rect frame, bool active})? prismUprightFold(
  Size size,
  Iterable<PrismReservedRegion> divisions,
) {
  for (final PrismReservedRegion(:frame, :active) in divisions) {
    if (frame.height > frame.width &&
        frame.left > precisionErrorTolerance &&
        frame.right < size.width - precisionErrorTolerance) {
      return (frame: frame, active: active);
    }
  }
  return null;
}

/// How far a search bar has moved up into its page's bar, from 0 to 1.
@internal
class SearchLift extends RetargetablePrismSpring {
  new({required super.vsync});

  static final SpringDescription spring = const PrismSpring(
    response: Duration(milliseconds: 300),
    bounce: .2,
  ).description;

  /// Share of the way at which the bar is gone, before the field crosses it.
  static const double _faded = .35;

  double _height = 0;
  double _resting = 0;

  /// What the bar loses of a header [height] tall, fixed when the search
  /// starts so that scrolling under it does not move the page twice, and
  /// measured again when the header at rest, [resting] tall, changes.
  double travel(double height, {required double resting}) {
    if (value == 0 || resting != _resting) _height = height;
    _resting = resting;
    return _height * value;
  }

  /// How far the title and the bar's buttons have gone.
  late final Animation<double> fade = drive(
    Animatable<double>.fromCallback(
      (value) => (value / _faded).clamp(0.0, 1.0),
    ),
  );
}

@internal
@immutable
class PrismChrome extends InheritedWidget {
  const new({
    super.key,
    required PrismChromePlacement this.placement,
    required EdgeInsets this.viewPadding,
    required super.child,
    this.axis,
    this.systemTabRail = false,
    this.tabBarMinimized = false,
    this.onTabBarExpand,
    this.tabBarSearch,
    this.tabBarRow,
    this.compactHeight = false,
  });

  const new window({super.key, required super.child})
    : placement = null,
      viewPadding = null,
      axis = null,
      systemTabRail = false,
      tabBarMinimized = false,
      onTabBarExpand = null,
      tabBarSearch = null,
      tabBarRow = null,
      compactHeight = false;

  final PrismChromePlacement? placement;

  final EdgeInsets? viewPadding;

  final Axis? axis;
  final bool systemTabRail;
  final bool tabBarMinimized;
  final VoidCallback? onTabBarExpand;
  final TabBarSearchChrome? tabBarSearch;
  final double? tabBarRow;

  /// Whether the window is too short for bars of the regular height.
  final bool compactHeight;

  static PrismChrome? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrismChrome>();

  static EdgeInsets viewPaddingOf(BuildContext context) =>
      maybeOf(context)?.viewPadding ?? MediaQuery.viewPaddingOf(context);

  @override
  bool updateShouldNotify(PrismChrome oldWidget) =>
      placement != oldWidget.placement ||
      viewPadding != oldWidget.viewPadding ||
      axis != oldWidget.axis ||
      systemTabRail != oldWidget.systemTabRail ||
      tabBarMinimized != oldWidget.tabBarMinimized ||
      onTabBarExpand != oldWidget.onTabBarExpand ||
      tabBarSearch != oldWidget.tabBarSearch ||
      tabBarRow != oldWidget.tabBarRow ||
      compactHeight != oldWidget.compactHeight;
}

@internal
@immutable
class PrismChromeInsetsScope extends InheritedWidget {
  const new({super.key, required this.insets, required super.child});

  final EdgeInsets insets;

  static EdgeInsets of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<PrismChromeInsetsScope>()
          ?.insets ??
      EdgeInsets.zero;

  @override
  bool updateShouldNotify(PrismChromeInsetsScope oldWidget) =>
      insets != oldWidget.insets;
}

@internal
@immutable
final class TabBarSearchChrome {
  const new({
    required this.search,
    required this.active,
    required this.previous,
    required this.onClose,
    required this.progress,
  });

  final int search;
  final bool active;
  final int previous;
  final VoidCallback onClose;
  final TabBarSearchProgress progress;

  bool get engaged => active || progress.value > 0;

  @override
  bool operator ==(Object other) =>
      other is TabBarSearchChrome &&
      other.search == search &&
      other.active == active &&
      other.previous == previous &&
      other.onClose == onClose &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(search, active, previous, onClose, progress);
}

@internal
final class TabBarSearchProgress extends ChangeNotifier
    implements ValueListenable<double> {
  new(this._curve) {
    _curve.addListener(notifyListeners);
  }

  static const double _contentStart = .4;

  /// The curve past which the keyboard's height is taken as its full one.
  static const double _openAt = .999;

  final Animation<double> _curve;
  bool _opening = false;
  double _keyboard = 0;
  double _from = 0;
  double _settled = 0;

  static double contentOf(double progress) =>
      ((progress - _contentStart) / (1 - _contentStart)).clamp(0.0, 1.0);

  double get keyboard => _keyboard;

  set keyboard(double value) {
    if (value == _keyboard) return;
    _keyboard = value;
    notifyListeners();
  }

  void start({required bool opening, required double keyboard}) {
    if (_opening && !opening && _keyboard > 0 && _curve.value >= _openAt) {
      _settled = _keyboard;
    }
    _opening = opening;
    _keyboard = keyboard;
    if (!opening) _from = keyboard;
  }

  @override
  double get value {
    final curve = _curve.value.clamp(0.0, 1.0);
    if (_opening) {
      return _settled > 0
          ? math.max(curve, (_keyboard / _settled).clamp(0.0, 1.0))
          : curve;
    }
    if (_from <= 0 || (curve <= 0 && _keyboard == _from)) return curve;
    return (_keyboard / _from).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _curve.removeListener(notifyListeners);
    super.dispose();
  }
}
