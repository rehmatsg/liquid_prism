import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';

/// The springs that carry a [PrismStretchTransform] to its next target.
@internal
class StretchSprings {
  new(TickerProvider vsync)
    : _scaleX = RetargetablePrismSpring(vsync: vsync)..value = 1,
      _scaleY = RetargetablePrismSpring(vsync: vsync)..value = 1,
      _driftX = RetargetablePrismSpring(vsync: vsync),
      _driftY = RetargetablePrismSpring(vsync: vsync);

  final RetargetablePrismSpring _scaleX;
  final RetargetablePrismSpring _scaleY;
  final RetargetablePrismSpring _driftX;
  final RetargetablePrismSpring _driftY;

  /// How far a badge may reach past the edge of what stretches.
  static const double badgeReach = 16;

  late final Listenable animation = Listenable.merge(_all);

  List<RetargetablePrismSpring> get _all => [
    _scaleX,
    _scaleY,
    _driftX,
    _driftY,
  ];

  PrismStretchTransform get value => PrismStretchTransform(
    scaleX: _scaleX.value,
    scaleY: _scaleY.value,
    offset: Offset(_driftX.value, _driftY.value),
  );

  /// Jumps to [target], ending any motion.
  set value(PrismStretchTransform target) {
    _scaleX.value = target.scaleX;
    _scaleY.value = target.scaleY;
    _driftX.value = target.offset.dx;
    _driftY.value = target.offset.dy;
  }

  Offset get driftVelocity => Offset(_driftX.velocity, _driftY.velocity);

  /// Springs to [target] until what is drawn [reach] from the centre moves by
  /// less than shows; a null [driftVelocity] carries on at the current one.
  void animateTo(
    PrismStretchTransform target,
    SpringDescription spring, {
    required double reach,
    required double pixelRatio,
    Offset? driftVelocity,
  }) {
    final scale = PrismSettle.precision(pixelsPerUnit: reach * pixelRatio);
    final drift = PrismSettle.precision(pixelsPerUnit: pixelRatio);
    springPrism(_scaleX, target.scaleX, spring, precision: scale);
    springPrism(_scaleY, target.scaleY, spring, precision: scale);
    springPrism(
      _driftX,
      target.offset.dx,
      spring,
      velocity: driftVelocity?.dx,
      precision: drift,
    );
    springPrism(
      _driftY,
      target.offset.dy,
      spring,
      velocity: driftVelocity?.dy,
      precision: drift,
    );
  }

  void stop() {
    for (final spring in _all) {
      spring.stop();
    }
  }

  void dispose() {
    for (final spring in _all) {
      spring.dispose();
    }
  }
}
