import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';

/// Four-spring controller driving a live [PrismStretchTransform].
@internal
final class PrismStretchController {
  new({required TickerProvider vsync})
    : scaleX = RetargetablePrismSpring(vsync: vsync)..value = 1,
      scaleY = RetargetablePrismSpring(vsync: vsync)..value = 1,
      driftX = RetargetablePrismSpring(vsync: vsync)..value = 0,
      driftY = RetargetablePrismSpring(vsync: vsync)..value = 0 {
    listenable = Listenable.merge([scaleX, scaleY, driftX, driftY]);
  }

  final AnimationController scaleX;
  final AnimationController scaleY;
  final AnimationController driftX;
  final AnimationController driftY;
  late final Listenable listenable;

  PrismStretchTransform get transform => PrismStretchTransform(
    scaleX: scaleX.value,
    scaleY: scaleY.value,
    offset: Offset(driftX.value, driftY.value),
  );

  Offset get driftVelocity => Offset(driftX.velocity, driftY.velocity);

  void reset() {
    scaleX.value = 1;
    scaleY.value = 1;
    driftX.value = 0;
    driftY.value = 0;
  }

  void setImmediate(PrismStretchTransform target) {
    scaleX.value = target.scaleX;
    scaleY.value = target.scaleY;
    driftX.value = target.offset.dx;
    driftY.value = target.offset.dy;
  }

  void animateTo(
    PrismStretchTransform target,
    SpringDescription spring, {
    bool immediate = false,
    double? scalePrecision,
    double? driftPrecision,
    Offset? driftVelocity,
  }) {
    springPrism(
      scaleX,
      target.scaleX,
      spring,
      immediate: immediate,
      precision: scalePrecision,
    );
    springPrism(
      scaleY,
      target.scaleY,
      spring,
      immediate: immediate,
      precision: scalePrecision,
    );
    springPrism(
      driftX,
      target.offset.dx,
      spring,
      velocity: driftVelocity?.dx,
      immediate: immediate,
      precision: driftPrecision,
    );
    springPrism(
      driftY,
      target.offset.dy,
      spring,
      velocity: driftVelocity?.dy,
      immediate: immediate,
      precision: driftPrecision,
    );
  }

  void stop() {
    scaleX.stop();
    scaleY.stop();
    driftX.stop();
    driftY.stop();
  }

  void dispose() {
    scaleX.dispose();
    scaleY.dispose();
    driftX.dispose();
    driftY.dispose();
  }
}
