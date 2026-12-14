import 'dart:math' as math;

import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/physical_scroll_metrics.dart';
import 'package:liquid_prism/src/navigation/prism_tab_bar.dart';

@internal
final class TabBarMinimization {
  static const double _distance = 65;

  final ValueNotifier<bool> minimized = ValueNotifier(false);
  PrismTabBarMinimizeBehavior _behavior = PrismTabBarMinimizeBehavior.never;
  double? _anchor;
  bool? _pending;
  bool _disposed = false;

  void configure(PrismTabBarMinimizeBehavior behavior) {
    if (behavior == _behavior) return;
    _behavior = behavior;
    _anchor = null;
    if (behavior == PrismTabBarMinimizeBehavior.never) _set(false);
  }

  void handle(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (_behavior == PrismTabBarMinimizeBehavior.never ||
        metrics.axis != Axis.vertical) {
      return;
    }
    final travelled = metrics.beyondTopInRange;
    final along = _behavior == PrismTabBarMinimizeBehavior.onScrollDown
        ? travelled
        : -travelled;
    switch (notification) {
      case ScrollStartNotification(dragDetails: _?):
        _anchor = along;
      case ScrollUpdateNotification(dragDetails: _?):
        final anchor = math.min(_anchor ?? along, along);
        _anchor = anchor;
        if (along - anchor >= _distance) _set(true);
      case ScrollUpdateNotification() || ScrollEndNotification():
        _anchor = null;
      default:
    }
    restoreAtEdge(metrics);
  }

  void restoreAtEdge(ScrollMetrics metrics) {
    if (metrics.axis != Axis.vertical || !(_pending ?? minimized.value)) {
      return;
    }
    final edge = switch (_behavior) {
      PrismTabBarMinimizeBehavior.onScrollDown => metrics.beyondTop,
      PrismTabBarMinimizeBehavior.onScrollUp => metrics.beyondBottom,
      PrismTabBarMinimizeBehavior.never => 0.0,
    };
    if (edge <= 0) _set(false);
  }

  void expand() => _set(false);

  bool get isMinimized => _pending ?? minimized.value;

  void restore(bool value) {
    _anchor = null;
    _pending = null;
    minimized.value = value;
  }

  void _set(bool value) {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      final scheduled = _pending != null;
      _pending = value;
      if (scheduled) return;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        final pending = _pending;
        _pending = null;
        if (!_disposed && pending != null) minimized.value = pending;
      });
      return;
    }
    _pending = null;
    minimized.value = value;
  }

  void dispose() {
    _disposed = true;
    minimized.dispose();
  }
}
