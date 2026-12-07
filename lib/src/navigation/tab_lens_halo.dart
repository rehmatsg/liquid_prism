import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';

@internal
class LensHalo extends CustomPainter {
  const new(
    this.centre,
    this.diameter,
    this.opacity,
    this.blurRadius, {
    required this.housing,
    required this.housingTransform,
  });
  final Offset centre;
  final double diameter;
  final double opacity;
  final double blurRadius;

  final PrismShape housing;
  final Matrix4 housingTransform;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipPath(housing.path(size).transform(housingTransform.storage))
      ..drawCircle(
        centre,
        diameter / 2,
        Paint()
          ..color = Color.from(alpha: opacity, red: 1, green: 1, blue: 1)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, blurRadius),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(LensHalo old) =>
      centre != old.centre ||
      diameter != old.diameter ||
      opacity != old.opacity ||
      blurRadius != old.blurRadius ||
      housing != old.housing ||
      housingTransform != old.housingTransform;
}
