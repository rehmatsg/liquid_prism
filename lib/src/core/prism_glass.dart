/// @docImport 'package:liquid_prism/src/core/prism_container_shape.dart';
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

part 'prism_container.dart';

/// The largest corner radius a shape accepts; it rounds any side fully.
@internal
const double prismMaxCornerRadius = 10000;

/// The largest backdrop blur sigma a surface, style or optics packet accepts.
@internal
const double prismMaxBlur = 12;

/// Material recipes supported by [PrismGlass].
///
/// {@category Surfaces & Glass}
enum PrismGlassVariant {
  /// Adaptive frosted glass.
  regular,

  /// Clear glass with minimal frost.
  clear,

  /// Pass-through material that draws only its child.
  identity,
}

/// Composable glass material configuration.
///
/// {@category Surfaces & Glass}
@immutable
final class PrismGlass with Diagnosticable {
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

  /// Linearly interpolates between [a] and [b].
  static PrismGlass? lerp(PrismGlass? a, PrismGlass? b, double t) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    if (a == null || b == null) return t < 0.5 ? a : b;
    return PrismGlass._(
      t < 0.5 ? a.variant : b.variant,
      prismLerpWhenSet(a.tintColor, b.tintColor, t, Color.lerp),
      t < 0.5 ? a.isInteractive : b.isInteractive,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<PrismGlassVariant>('variant', variant))
      ..add(ColorProperty('tintColor', tintColor, defaultValue: null))
      ..add(
        FlagProperty(
          'isInteractive',
          value: isInteractive,
          ifTrue: 'interactive',
        ),
      );
  }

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

  /// Corners that follow the enclosing container's corners.
  concentric,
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
///
/// {@category Surfaces & Glass}
@immutable
final class PrismShape with Diagnosticable {
  /// Continuous superellipse rounded rectangle.
  const new rect({double cornerRadius = 24})
    : radius = cornerRadius,
      isCircle = false,
      isSmooth = true,
      _contour = PrismContour.box,
      _corners = null,
      _border = null,
      _direction = null,
      _fallback = null,
      _container = null,
      assert(
        cornerRadius >= 0 && cornerRadius <= prismMaxCornerRadius,
        'cornerRadius must be between 0 and 10000.',
      );

  const new _(
    this.radius,
    this.isCircle,
    this.isSmooth,
    this._contour, [
    this._corners,
    this._border,
    this._direction,
    this._fallback,
    this._container,
  ]);

  /// Circular-arc rounded rectangle.
  const new roundedRect({double cornerRadius = 24})
    : radius = cornerRadius,
      isCircle = false,
      isSmooth = false,
      _contour = PrismContour.box,
      _corners = null,
      _border = null,
      _direction = null,
      _fallback = null,
      _container = null,
      assert(
        cornerRadius >= 0 && cornerRadius <= prismMaxCornerRadius,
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
       _contour = PrismContour.uneven,
       _corners = (topLeading, topTrailing, bottomTrailing, bottomLeading),
       _border = null,
       _direction = null,
       _fallback = null,
       _container = null,
       assert(
         topLeading >= 0 &&
             topTrailing >= 0 &&
             bottomLeading >= 0 &&
             bottomTrailing >= 0,
         'corner radii must be non-negative.',
       );

  /// Outer path of [border], resolved for the ambient text direction.
  const new custom(ShapeBorder border)
    : this._(0, false, false, PrismContour.custom, null, border);

  /// Corners concentric with the enclosing [PrismContainerShape], or [minimum].
  const new concentric({double minimum = 0, this._fallback})
    : radius = minimum,
      isCircle = false,
      isSmooth = true,
      _contour = PrismContour.concentric,
      _corners = null,
      _border = null,
      _direction = null,
      _container = null,
      assert(minimum >= 0, 'minimum must be non-negative.');

  /// Continuous capsule with radius clamped to half the shortest side.
  static const PrismShape capsule = PrismShape.rect(
    cornerRadius: prismMaxCornerRadius,
  );

  /// Circle inscribed in the available layout bounds.
  static const PrismShape circle = PrismShape._(
    prismMaxCornerRadius,
    true,
    false,
    PrismContour.box,
  );

  /// Ellipse filling the available layout bounds.
  static const PrismShape ellipse = PrismShape._(
    prismMaxCornerRadius,
    false,
    false,
    PrismContour.ellipse,
  );

  /// Nominal corner radius: the largest when uneven, the least when concentric.
  final double radius;

  /// Whether this shape is an inscribed circle.
  final bool isCircle;

  /// Whether this shape uses continuous superellipse corners.
  final bool isSmooth;

  final PrismContour _contour;

  final PrismCornerRadii? _corners;
  final ShapeBorder? _border;
  final TextDirection? _direction;
  final PrismShape? _fallback;
  final PrismContainer? _container;

  /// Bounds rectangle for this shape within [size].
  Rect rect(Size size) => isCircle
      ? Rect.fromCenter(
          center: size.center(Offset.zero),
          width: size.shortestSide,
          height: size.shortestSide,
        )
      : Offset.zero & size;

  /// Rounded rectangle approximation of this shape within [size].
  RRect outline(Size size) => switch (_contour) {
    PrismContour.concentric => live.outline(size),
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

  /// Exact clip and stroke path within [size], with leading corners placed
  /// for [textDirection] when the shape is not yet resolved.
  Path path(Size size, {TextDirection? textDirection}) {
    if (textDirection != null) {
      final resolved = resolve(textDirection);
      if (!identical(resolved, this)) return resolved.path(size);
    }
    return switch (_contour) {
      PrismContour.concentric => live.path(size),
      PrismContour.box when isSmooth => RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(effectiveRadius(size)),
      ).getOuterPath(rect(size)),
      PrismContour.uneven when isSmooth =>
        Path()..addRSuperellipse(_superellipse(size)),
      PrismContour.box ||
      PrismContour.uneven => Path()..addRRect(outline(size)),
      PrismContour.ellipse => Path()..addOval(rect(size)),
      PrismContour.custom => _border!.getOuterPath(
        rect(size),
        textDirection: _direction,
      ),
    };
  }

  /// Linearly interpolates between [a] and [b].
  static PrismShape? lerp(PrismShape? a, PrismShape? b, double t) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    if (a == null || b == null) return t < 0.5 ? a : b;
    if (a.contour == PrismContour.box &&
        b.contour == PrismContour.box &&
        !a.isCircle &&
        !b.isCircle &&
        a.radius < prismMaxCornerRadius &&
        b.radius < prismMaxCornerRadius &&
        a.isSmooth == b.isSmooth) {
      final r = prismLerpDouble(
        a.radius,
        b.radius,
        t,
        min: 0,
        max: prismMaxCornerRadius,
      )!;
      return a.isSmooth
          ? PrismShape.rect(cornerRadius: r)
          : PrismShape.roundedRect(cornerRadius: r);
    }
    return t < 0.5 ? a : b;
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<double>('radius', radius))
      ..add(DiagnosticsProperty<bool>('isCircle', isCircle))
      ..add(DiagnosticsProperty<bool>('isSmooth', isSmooth))
      ..add(EnumProperty<PrismContour>('contour', _contour))
      ..add(
        DiagnosticsProperty<PrismCornerRadii>(
          'corners',
          _corners,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<ShapeBorder>('border', _border, defaultValue: null),
      )
      ..add(
        EnumProperty<TextDirection>(
          'direction',
          _direction,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismShape>(
          'fallback',
          _fallback,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismContainer>(
          'container',
          _container,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismShape &&
          other.radius == radius &&
          other.isCircle == isCircle &&
          other.isSmooth == isSmooth &&
          other._contour == _contour &&
          other._corners == _corners &&
          other._border == _border &&
          other._direction == _direction &&
          other._fallback == _fallback &&
          identical(other._container, _container);

  @override
  int get hashCode => Object.hash(
    radius,
    isCircle,
    isSmooth,
    _contour,
    _corners,
    _border,
    _direction,
    _fallback,
    identityHashCode(_container),
  );
}

/// Internal geometry and resolution helpers for [PrismShape].
@internal
extension PrismShapeInternal on PrismShape {
  /// How this shape describes its contour.
  PrismContour get contour => _contour;

  /// The container a bound concentric shape follows, otherwise null.
  PrismContainer? get boundContainer => _container;

  /// The shape drawn now; a concentric shape asks its container.
  PrismShape get live => _contour != PrismContour.concentric
      ? this
      : _container?.contour ??
            _fallback?.live ??
            PrismShape.rect(cornerRadius: radius);

  /// This concentric shape, resolved against [container] whenever it draws.
  PrismShape bind(PrismContainer container) =>
      _contour != PrismContour.concentric || identical(_container, container)
      ? this
      : PrismShape._(
          radius,
          false,
          true,
          _contour,
          null,
          null,
          _direction,
          _fallback,
          container,
        );

  /// Corner radius clamped to half the shortest side of [size].
  double effectiveRadius(Size size) => _contour == PrismContour.concentric
      ? live.effectiveRadius(size)
      : radius.clamp(0, size.shortestSide / 2).toDouble();

  /// Radii this shape draws at each corner within [size], scaled to fit.
  PrismCornerRadii cornerRadii(Size size) {
    if (_contour == PrismContour.concentric) return live.cornerRadii(size);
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
  PrismShape resolve(TextDirection direction) {
    if (_direction != null) return this;
    switch (_contour) {
      case PrismContour.box || PrismContour.ellipse:
        return this;
      case PrismContour.custom:
        return PrismShape._(
          0,
          false,
          false,
          _contour,
          null,
          _border,
          direction,
        );
      case PrismContour.concentric:
        return PrismShape._(
          radius,
          false,
          true,
          _contour,
          null,
          null,
          direction,
          _fallback?.resolve(direction),
          _container,
        );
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
          _contour,
          direction == TextDirection.rtl
              ? (topTrailing, topLeading, bottomLeading, bottomTrailing)
              : _corners,
          null,
          direction,
        );
    }
  }

  /// Border that paints this shape with [side] in fallback decorations.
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
    return switch (_contour) {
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
      PrismContour.concentric => live.border(side),
    };
  }
}

@internal
extension PrismGlassColors on PrismGlass {
  PrismGlass resolve(PrismColorResolver colors) =>
      tint(colors.maybe(tintColor));
}
