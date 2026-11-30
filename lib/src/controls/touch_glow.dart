import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';

/// Touch glow state carried from an interactive glass control to its surface.
@internal
@immutable
class PrismTouchGlow {
  /// Creates glow state for a touch at [position] in global coordinates.
  const new({required this.position, required this.level, this.spread = 1});

  /// Touch location in global coordinates.
  final Offset position;

  /// Normalized presence of the glow.
  final double level;

  /// Halo scale: one under the finger, two once it leaves, four on release.
  final double spread;

  static const double _smallSide = 44;
  static const double _largeSide = 160;
  static const double _compactLongest = 80;

  static double _short(Size size) =>
      ((size.shortestSide - _smallSide) / (_largeSide - _smallSide)).clamp(
        0.0,
        1.0,
      );

  /// Native fill glow opacity for a control of [size].
  static double fillOpacity(Size size) =>
      size.isEmpty ? 1 : math.max(.3, 1 - _short(size));

  /// Native halo opacity for a control of [size].
  static double haloOpacity(Size size) => size.longestSide <= _compactLongest
      ? 1
      : ui.lerpDouble(.3, .19, _short(size))!;

  /// Native halo diameter for a control of [size].
  static double haloDiameter(Size size) => 1.5 * size.shortestSide;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTouchGlow &&
          other.position == position &&
          other.level == level &&
          other.spread == spread;

  @override
  int get hashCode => Object.hash(position, level, spread);
}

/// Paints the touch halo beneath [child], clipped to [shape].
@internal
class PrismTouchGlowLayer extends SingleChildRenderObjectWidget {
  /// Creates a halo layer for [glow].
  const new({
    super.key,
    required this.glow,
    required this.shape,
    required this.dark,
    required this.headroom,
    super.child,
  });

  /// Glow state, or null when no touch is active.
  final PrismTouchGlow? glow;

  /// Contour that clips the halo.
  final PrismShape shape;

  /// Whether the surface uses the dark material.
  final bool dark;

  /// Display headroom available for the light-material halo.
  final double headroom;

  @override
  RenderPrismTouchGlow createRenderObject(BuildContext context) =>
      RenderPrismTouchGlow()..update(glow, shape, headroom, dark: dark);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderPrismTouchGlow renderObject,
  ) => renderObject.update(glow, shape, headroom, dark: dark);
}

/// Render object that paints a touch halo beneath its child.
@internal
class RenderPrismTouchGlow extends RenderProxyBox {
  PrismTouchGlow? _glow;
  PrismShape _shape = PrismShape.capsule;
  bool _dark = false;
  double _headroom = 1;

  /// Replaces the painted state and repaints when it changed.
  void update(
    PrismTouchGlow? glow,
    PrismShape shape,
    double headroom, {
    required bool dark,
  }) {
    if (_glow == glow &&
        _shape == shape &&
        _headroom == headroom &&
        _dark == dark) {
      return;
    }
    _glow = glow;
    _shape = shape;
    _headroom = headroom;
    _dark = dark;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final glow = _glow;
    final opacity = glow == null
        ? 0.0
        : PrismTouchGlow.haloOpacity(size) *
              glow.level.clamp(0.0, 1.0) *
              ui.lerpDouble(1, .5, (glow.spread - 1).clamp(0.0, 1.0))!;
    final lit = _dark || _headroom > 1;
    if (glow != null && opacity > .002 && lit && !size.isEmpty) {
      final local = globalToLocal(glow.position);
      final centre = Offset(
        local.dx.clamp(0.0, size.width),
        local.dy.clamp(0.0, size.height),
      );
      final diameter = PrismTouchGlow.haloDiameter(size) * glow.spread;
      final value = _dark ? 1.0 : _headroom;
      context.canvas
        ..save()
        ..translate(offset.dx, offset.dy)
        ..clipPath(_shape.path(size))
        ..drawCircle(
          centre,
          diameter / 2,
          Paint()
            ..color = Color.from(
              alpha: opacity,
              red: value,
              green: value,
              blue: value,
              colorSpace: _dark
                  ? ui.ColorSpace.sRGB
                  : ui.ColorSpace.extendedSRGB,
            )
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, diameter / 2),
        )
        ..restore();
    }
    super.paint(context, offset);
  }
}
