import 'dart:math' as math;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/layout_deferral.dart';
import 'package:liquid_prism/src/navigation/physical_scroll_metrics.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';

@internal
PrismNavigationBarStyle resolveNavigationMinimization(
  PrismNavigationBarStyle style, {
  required bool rail,
  required bool hasTitle,
}) {
  if (!rail) return style;
  final automatic =
      style.minimizationBehavior == null ||
      style.minimizationBehavior == PrismMinimizationBehavior.automatic;
  return style.copyWith(
    minimizationBehavior: automatic && hasTitle
        ? PrismMinimizationBehavior.onScrollDown
        : style.minimizationBehavior,
    minimizationRestoration: automatic
        ? PrismMinimizationRestoration.automatic
        : style.minimizationRestoration,
    minimizationSafeArea:
        style.minimizationSafeArea == PrismMinimizationSafeArea.disabled
        ? PrismMinimizationSafeArea.disabled
        : PrismMinimizationSafeArea.enabled,
  );
}

@internal
class NavigationBarMinimization {
  new({required TickerProvider vsync})
    : progress = AnimationController(vsync: vsync);

  static const double _defaultThreshold = 40 / 3;

  final AnimationController progress;

  double get distance => progress.value * _extent;

  final ValueNotifier<bool> revealed = ValueNotifier(false);
  PrismMinimizationBehavior _behavior = PrismMinimizationBehavior.never;
  PrismMinimizationRestoration _restoration =
      PrismMinimizationRestoration.automatic;
  double _pixels = 0;
  double _collapseExtent = 0;
  double _extent = 1;
  double _threshold = _defaultThreshold;
  double _hidden = 0;
  final _layout = LayoutDeferral();
  bool _disposed = false;
  bool _revealed = false;

  void configure(
    PrismNavigationBarStyle style, {
    double? extent,
    double collapseExtent = 0,
  }) {
    final behavior =
        style.minimizationBehavior ?? PrismMinimizationBehavior.automatic;
    if (behavior != _behavior) {
      _hidden = 0;
      _revealed = false;
    }
    _behavior = behavior;
    final restoration =
        style.minimizationRestoration ?? PrismMinimizationRestoration.automatic;
    if (restoration != _restoration) _revealed = false;
    _restoration = restoration;
    _collapseExtent = collapseExtent;
    if (extent != null) setExtent(extent);

    _threshold =
        style.minimizationThreshold ??
        (behavior == PrismMinimizationBehavior.onScrollDown
            ? 0
            : _defaultThreshold);
    _hidden = _hidden.clamp(0.0, _extent);
    _publish();
  }

  void setExtent(double extent) {
    final fraction = _hidden / _extent;
    _extent = math.max<double>(1, extent);
    _hidden = fraction * _extent;
  }

  void update(ScrollMetrics metrics, {bool dimensionsChanged = false}) {
    if (metrics.axis != Axis.vertical) return;
    final pixels = metrics.beyondTopInRange;
    final delta = _pastThreshold(pixels) - _pastThreshold(_pixels);
    _pixels = pixels;
    if (dimensionsChanged && pixels != 0) return;
    switch (_behavior) {
      case PrismMinimizationBehavior.automatic:
      case PrismMinimizationBehavior.never:
        _hidden = 0;
      case PrismMinimizationBehavior.onScrollDown:
        final previous = _hidden;
        if (pixels == 0) {
          _hidden = 0;
          _revealed = false;
        } else if (delta > 0 ||
            _restoration != PrismMinimizationRestoration.atScrollEdge) {
          _hidden = (_hidden + delta).clamp(0.0, _extent);
          if (_hidden < previous) _revealed = true;
        } else {
          _hidden = math.min(_hidden, _pastThreshold(pixels));
        }
        if (_hidden >= _extent) _revealed = false;
      case PrismMinimizationBehavior.onScrollUp:
        _hidden = pixels == 0 ? 0 : (_hidden - delta).clamp(0.0, _extent);
    }
    _publish();
  }

  void reset(ScrollMetrics? metrics) {
    _pixels = _scrolled(metrics);
    _hidden = 0;
    _revealed = false;
    _publish();
  }

  double get hiddenFraction => _hidden / _extent;

  bool get isRevealed => _revealed;

  void restore(
    ScrollMetrics? metrics, {
    required double hidden,
    required bool revealed,
  }) {
    _pixels = _scrolled(metrics);
    _hidden = hidden.clamp(0.0, 1.0) * _extent;
    _revealed = revealed;
    progress.value = hiddenFraction;
    this.revealed.value = _revealed;
  }

  double _scrolled(ScrollMetrics? metrics) =>
      metrics == null || metrics.axis != Axis.vertical
      ? 0
      : metrics.beyondTopInRange;

  double _pastThreshold(double pixels) =>
      math.max(0, pixels - _collapseExtent - _threshold);

  void _publish() {
    if (_disposed) return;
    final value = hiddenFraction;
    if (progress.value == value && revealed.value == _revealed) return;
    if (_layout.defers(_publish)) return;
    progress.value = value;
    revealed.value = _revealed;
  }

  void dispose() {
    _disposed = true;
    progress.dispose();
    revealed.dispose();
  }
}

@internal
class NavigationBarPresence extends StatelessWidget {
  const new({
    super.key,
    required this.progress,
    required this.child,
    this.fades = true,
    this.materialize = false,
  });
  final Animation<double> progress;
  final bool fades;

  /// Whether glass changes its lens as it fades, not only its strength.
  final bool materialize;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    builder: (context, child) => Visibility(
      visible: progress.value < 1,
      maintainState: true,
      maintainAnimation: true,
      maintainSize: true,
      child: fades
          ? PrismPresence(
              progress: ReverseAnimation(progress),
              materialize: materialize,
              contentBlur: 0,
              child: child!,
            )
          : child!,
    ),
    child: child,
  );
}
