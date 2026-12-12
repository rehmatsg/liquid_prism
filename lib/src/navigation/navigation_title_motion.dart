import 'package:flutter/foundation.dart' show internal;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/navigation/physical_scroll_metrics.dart';
import 'package:liquid_prism/src/navigation/prism_navigation_bar_style.dart';

@internal
const largeTitleSnapDuration = Duration(milliseconds: 300);

@internal
const Curve largeTitleSnapCurve = Curves.easeOutCubic;

@internal
double? largeTitleSnapTarget(ScrollMetrics metrics, double rowExtent) {
  final distance = metrics.beyondTop;
  if (distance <= 0 || distance >= rowExtent) return null;
  if (metrics.maxScrollExtent - metrics.minScrollExtent < rowExtent) {
    return null;
  }
  return metrics.topPixels +
      metrics.towardBottom(distance * 2 < rowExtent ? 0 : rowExtent);
}

@internal
void animateNavigationTitle({
  required AnimationController large,
  required AnimationController inline,
  required PrismNavigationBarStyle style,
  required bool collapsed,
  required bool immediate,
  required bool Function() isMounted,
}) {
  assert(
    style.largeTitleFadeDuration == null ||
        !style.largeTitleFadeDuration!.isNegative,
    'largeTitleFadeDuration must not be negative.',
  );
  assert(
    style.inlineTitleDelay == null || !style.inlineTitleDelay!.isNegative,
    'inlineTitleDelay must not be negative.',
  );
  void animate() {
    if (!isMounted()) return;
    final target = collapsed ? 1.0 : 0.0;
    if (immediate) {
      large.value = inline.value = target;
      return;
    }
    large
      ..stop()
      ..animateTo(
        target,
        duration:
            style.largeTitleFadeDuration ?? const Duration(milliseconds: 200),
        curve: style.largeTitleFadeCurve ?? Curves.easeInOut,
      );
    springPrism(
      inline,
      target,
      (collapsed
              ? style.revealSpring ?? PrismNavigationBarDefaults.titleSpring
              : style.hideSpring ?? PrismNavigationBarDefaults.titleHideSpring)
          .description,
      precision: .005,
      delay: style.inlineTitleDelay ?? const Duration(milliseconds: 12),
    );
  }

  if ((immediate || style.largeTitleFadeDuration == Duration.zero) &&
      SchedulerBinding.instance.schedulerPhase ==
          SchedulerPhase.persistentCallbacks) {
    SchedulerBinding.instance.addPostFrameCallback((_) => animate());
  } else {
    animate();
  }
}
