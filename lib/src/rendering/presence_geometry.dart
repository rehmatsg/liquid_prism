import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_stretch.dart';

@internal
abstract interface class PrismPresenceGeometry {
  PrismStretchTransform stretchFor(RenderBox surface);

  double get contentScale;

  bool get materializes;
}

@internal
class PrismPresenceGeometryScope extends InheritedWidget {
  const new({required this.geometry, required super.child, super.key});

  final PrismPresenceGeometry? geometry;

  static PrismPresenceGeometry? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<PrismPresenceGeometryScope>()
      ?.geometry;

  @override
  bool updateShouldNotify(PrismPresenceGeometryScope oldWidget) =>
      geometry != oldWidget.geometry;
}
