import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Material recipes supported by [PrismGlass].
enum PrismGlassVariant {
  /// Adaptive frosted glass.
  regular,

  /// Clear glass with minimal frost.
  clear,

  /// Pass-through material that draws only its child.
  identity,
}

/// Composable glass material configuration.
@immutable
final class PrismGlass {
  const new _(this.variant, this.tintColor, this.isInteractive);

  /// Standard adaptive frosted glass.
  static const PrismGlass regular = PrismGlass._(
    PrismGlassVariant.regular,
    null,
    false,
  );

  /// Clear optical glass with minimal frost.
  static const PrismGlass clear = PrismGlass._(
    PrismGlassVariant.clear,
    null,
    false,
  );

  /// Pass-through material that draws only its child.
  static const PrismGlass identity = PrismGlass._(
    PrismGlassVariant.identity,
    null,
    false,
  );

  /// Underlying material recipe.
  final PrismGlassVariant variant;

  /// Optional tint color blended with the material.
  final Color? tintColor;

  /// Whether press feedback is enabled for this surface.
  final bool isInteractive;

  /// Returns a copy with [color] applied as the tint; pass null to clear.
  PrismGlass tint(Color? color) => PrismGlass._(variant, color, isInteractive);

  /// Returns a copy with interactive press feedback set to [enabled].
  PrismGlass interactive([bool enabled = true]) =>
      PrismGlass._(variant, tintColor, enabled);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismGlass &&
          other.variant == variant &&
          other.tintColor == tintColor &&
          other.isInteractive == isInteractive;

  @override
  int get hashCode => Object.hash(variant, tintColor, isInteractive);
}

/// How a [PrismShape] describes its contour.
@internal
enum PrismContour {
  /// A rounded rectangle with one radius, a capsule or an inscribed circle.
  box,

  /// A rounded rectangle with a radius per corner.
  uneven,

  /// An ellipse filling the bounds.
  ellipse,

  /// The outer path of a [ShapeBorder].
  custom,
}

/// Corner radii of a [PrismShape] from the top left, clockwise.
@internal
typedef PrismCornerRadii = (
  double topLeft,
  double topRight,
  double bottomRight,
  double bottomLeft,
);

/// Contour geometry used for glass optics, clipping, and shadows.
@immutable
final class PrismShape {
  /// Continuous superellipse rounded rectangle.
  const new rect({double cornerRadius = 24})
    : radius = cornerRadius,
      isCircle = false,
      isSmooth = true,
      contour = PrismContour.box,
      _corners = null,
      _border = null,
      _direction = null,
      assert(
        cornerRadius >= 0 && cornerRadius <= 10000,
        'cornerRadius must be between 0 and 10000.',
      );

  const new _(
    this.radius,
    this.isCircle,
    this.isSmooth,
    this.contour,
    this._corners,
    this._border,
    this._direction,
  );

  /// Circular-arc rounded rectangle.
  const new roundedRect({double cornerRadius = 24})
    : radius = cornerRadius,
      isCircle = false,
      isSmooth = false,
      contour = PrismContour.box,
      _corners = null,
      _border = null,
      _direction = null,
      assert(
        cornerRadius >= 0 && cornerRadius <= 10000,
        'cornerRadius must be between 0 and 10000.',
      );

  /// Rounded rectangle with a radius per corner; leading follows the text.
  const new uneven({
    double topLeading = 0,
    double topTrailing = 0,
    double bottomLeading = 0,
    double bottomTrailing = 0,
    bool smooth = true,
  }) : radius =
           topLeading >= topTrailing &&
               topLeading >= bottomLeading &&
               topLeading >= bottomTrailing
           ? topLeading
           : topTrailing >= bottomLeading && topTrailing >= bottomTrailing
           ? topTrailing
           : bottomLeading >= bottomTrailing
           ? bottomLeading
           : bottomTrailing,
       isCircle = false,
       isSmooth = smooth,
       contour = PrismContour.uneven,
       _corners = (topLeading, topTrailing, bottomTrailing, bottomLeading),
       _border = null,
       _direction = null,
       assert(
         topLeading >= 0 &&
             topTrailing >= 0 &&
             bottomLeading >= 0 &&
             bottomTrailing >= 0,
         'corner radii must be non-negative.',
       );

  /// Outer path of [border], resolved for the ambient text direction.
  const new custom(ShapeBorder border)
    : this._(0, false, false, PrismContour.custom, null, border, null);

  /// Continuous capsule with radius clamped to half the shortest side.
  static const PrismShape capsule = PrismShape.rect(cornerRadius: 10000);

  /// Circle inscribed in the available layout bounds.
  static const PrismShape circle = PrismShape._(
    10000,
    true,
    false,
    PrismContour.box,
    null,
    null,
    null,
  );

  /// Ellipse filling the available layout bounds.
  static const PrismShape ellipse = PrismShape._(
    10000,
    false,
    false,
    PrismContour.ellipse,
    null,
    null,
    null,
  );

  /// Nominal corner radius in logical pixels; the largest corner when uneven.
  final double radius;

  /// Whether this shape is an inscribed circle.
  final bool isCircle;

  /// Whether this shape uses continuous superellipse corners.
  final bool isSmooth;

  /// How this shape describes its contour.
  @internal
  final PrismContour contour;

  final PrismCornerRadii? _corners;
  final ShapeBorder? _border;
  final TextDirection? _direction;

  /// Corner radius clamped to half the shortest side of [size].
  @internal
  double effectiveRadius(Size size) =>
      radius.clamp(0, size.shortestSide / 2).toDouble();

  /// Radii this shape draws at each corner within [size], scaled to fit.
  @internal
  PrismCornerRadii cornerRadii(Size size) {
    final corners = _corners;
    if (corners == null) {
      final radius = effectiveRadius(rect(size).size);
      return (radius, radius, radius, radius);
    }
    final (topLeft, topRight, bottomRight, bottomLeft) = corners;
    var scale = 1.0;
    for (final (sum, side) in [
      (topLeft + topRight, size.width),
      (bottomLeft + bottomRight, size.width),
      (topLeft + bottomLeft, size.height),
      (topRight + bottomRight, size.height),
    ]) {
      if (sum > side) scale = math.min(scale, side / sum);
    }
    return (
      topLeft * scale,
      topRight * scale,
      bottomRight * scale,
      bottomLeft * scale,
    );
  }

  /// This shape with leading and trailing corners placed for [direction].
  @internal
  PrismShape resolve(TextDirection direction) {
    if (_direction != null) return this;
    switch (contour) {
      case PrismContour.box || PrismContour.ellipse:
        return this;
      case PrismContour.custom:
        return PrismShape._(0, false, false, contour, null, _border, direction);
      case PrismContour.uneven:
        final (topLeading, topTrailing, bottomTrailing, bottomLeading) =
            _corners!;
        if (topLeading == topTrailing &&
            topLeading == bottomTrailing &&
            topLeading == bottomLeading) {
          return isSmooth
              ? PrismShape.rect(cornerRadius: topLeading)
              : PrismShape.roundedRect(cornerRadius: topLeading);
        }
        return PrismShape._(
          radius,
          false,
          isSmooth,
          contour,
          direction == TextDirection.rtl
              ? (topTrailing, topLeading, bottomLeading, bottomTrailing)
              : _corners,
          null,
          direction,
        );
    }
  }

  /// Bounds rectangle for this shape within [size].
  Rect rect(Size size) => isCircle
      ? Rect.fromCenter(
          center: size.center(Offset.zero),
          width: size.shortestSide,
          height: size.shortestSide,
        )
      : Offset.zero & size;

  /// Rounded rectangle approximation of this shape within [size].
  RRect outline(Size size) => switch (contour) {
    PrismContour.box => RRect.fromRectAndRadius(
      rect(size),
      Radius.circular(radius),
    ).scaleRadii(),
    PrismContour.ellipse => RRect.fromRectXY(
      rect(size),
      size.width / 2,
      size.height / 2,
    ),
    PrismContour.uneven || PrismContour.custom => _cornered(size),
  };

  RRect _cornered(Size size) {
    final (topLeft, topRight, bottomRight, bottomLeft) = cornerRadii(size);
    return RRect.fromRectAndCorners(
      rect(size),
      topLeft: Radius.circular(topLeft),
      topRight: Radius.circular(topRight),
      bottomRight: Radius.circular(bottomRight),
      bottomLeft: Radius.circular(bottomLeft),
    );
  }

  RSuperellipse _superellipse(Size size) {
    final (topLeft, topRight, bottomRight, bottomLeft) = cornerRadii(size);
    return RSuperellipse.fromRectAndCorners(
      rect(size),
      topLeft: Radius.circular(topLeft),
      topRight: Radius.circular(topRight),
      bottomRight: Radius.circular(bottomRight),
      bottomLeft: Radius.circular(bottomLeft),
    );
  }

  /// Exact clip and stroke path for this shape within [size].
  Path path(Size size) => switch (contour) {
    PrismContour.box when isSmooth => RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(effectiveRadius(size)),
    ).getOuterPath(rect(size)),
    PrismContour.uneven when isSmooth =>
      Path()..addRSuperellipse(_superellipse(size)),
    PrismContour.box || PrismContour.uneven => Path()..addRRect(outline(size)),
    PrismContour.ellipse => Path()..addOval(rect(size)),
    PrismContour.custom => _border!.getOuterPath(
      rect(size),
      textDirection: _direction,
    ),
  };

  /// Border that paints this shape with [side] in fallback decorations.
  @internal
  ShapeBorder border(BorderSide side) {
    final corners = switch (_corners) {
      null => BorderRadius.circular(radius),
      (final topLeft, final topRight, final bottomRight, final bottomLeft) =>
        BorderRadius.only(
          topLeft: Radius.circular(topLeft),
          topRight: Radius.circular(topRight),
          bottomRight: Radius.circular(bottomRight),
          bottomLeft: Radius.circular(bottomLeft),
        ),
    };
    return switch (contour) {
      PrismContour.box || PrismContour.uneven when isSmooth =>
        RoundedSuperellipseBorder(borderRadius: corners, side: side),
      PrismContour.box when isCircle => CircleBorder(side: side),
      PrismContour.box || PrismContour.uneven => RoundedRectangleBorder(
        borderRadius: corners,
        side: side,
      ),
      PrismContour.ellipse => OvalBorder(side: side),
      PrismContour.custom => switch (_border!) {
        final OutlinedBorder outlined => outlined.copyWith(side: side),
        final border => border,
      },
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismShape &&
          other.radius == radius &&
          other.isCircle == isCircle &&
          other.isSmooth == isSmooth &&
          other.contour == contour &&
          other._corners == _corners &&
          other._border == _border &&
          other._direction == _direction;

  @override
  int get hashCode => Object.hash(
    radius,
    isCircle,
    isSmooth,
    contour,
    _corners,
    _border,
    _direction,
  );
}

/// Clips its child to a [PrismShape] placed for the ambient text direction.
@internal
class PrismShapeClip extends StatelessWidget {
  const new({super.key, required this.shape, this.child});

  final PrismShape shape;

  final Widget? child;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: _PrismShapeClipper(
      shape.resolve(Directionality.maybeOf(context) ?? TextDirection.ltr),
    ),
    child: child,
  );
}

class _PrismShapeClipper extends CustomClipper<Path> {
  const new(this.shape);

  final PrismShape shape;

  @override
  Path getClip(Size size) => shape.path(size);

  @override
  bool shouldReclip(_PrismShapeClipper oldClipper) => shape != oldClipper.shape;
}
