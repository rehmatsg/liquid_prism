import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';

/// Hyperbolic rubber-band resistance matching iOS scroll views and sheets.
@immutable
class PrismRubberBand with Diagnosticable {
  /// Creates rubber-band physics with asymptotic [limit] and [coefficient].
  const new({
    this.limit = 55,
    this.coefficient = 0.55,
    this.releaseSpring = const PrismSpring(bounce: 0),
  }) : assert(limit >= 0, 'limit must be non-negative.'),
       assert(coefficient >= 0, 'coefficient must be non-negative.');

  /// Preset tuned for over-dragging sheets past a detent.
  static const PrismRubberBand sheet = PrismRubberBand(
    limit: 42,
    releaseSpring: PrismSpring(
      response: Duration(milliseconds: 380),
      bounce: 0,
    ),
  );

  /// Maximum asymptotic displacement in logical pixels.
  final double limit;

  /// Initial resistance slope at zero displacement.
  final double coefficient;

  /// Spring returning a rubber-banded offset to rest.
  final PrismSpring releaseSpring;

  /// Maps an unconstrained [offset] through hyperbolic rubber-band resistance.
  double transform(double offset) {
    if (offset == 0 || limit <= 0 || coefficient <= 0) return 0;
    final magnitude = offset.abs();
    final damped =
        (magnitude * coefficient * limit) / (magnitude * coefficient + limit);
    return offset.isNegative ? -damped : damped;
  }

  /// Maps a 2D [offset] per axis or radially through rubber-band resistance.
  Offset transformOffset(Offset offset, {bool radial = false}) {
    if (offset == Offset.zero) return Offset.zero;
    if (!radial) return Offset(transform(offset.dx), transform(offset.dy));
    final distance = offset.distance;
    return distance <= 0
        ? Offset.zero
        : offset * (transform(distance) / distance);
  }

  /// Clamps [value] to `[min, max]` with rubber-band resistance past bounds.
  double clamp(double value, double min, double max) {
    assert(min <= max, 'min must be less than or equal to max.');
    if (value < min) return min + transform(value - min);
    if (value > max) return max + transform(value - max);
    return value;
  }

  /// Inverts [transform], returning the raw offset that produces [damped].
  double inverse(double damped) {
    if (damped == 0 || limit <= 0 || coefficient <= 0) return 0;
    final magnitude = damped.abs();
    if (magnitude >= limit) {
      return damped.isNegative ? double.negativeInfinity : double.infinity;
    }
    final raw = (magnitude * limit) / (coefficient * (limit - magnitude));
    return damped.isNegative ? -raw : raw;
  }

  /// Instantaneous resistance slope at [offset].
  double slope(double offset) {
    if (limit <= 0 || coefficient <= 0) return 0;
    final denom = offset.abs() * coefficient / limit + 1;
    return coefficient / (denom * denom);
  }

  /// Returns a copy with specified fields replaced.
  PrismRubberBand copyWith({
    double? limit,
    double? coefficient,
    PrismSpring? releaseSpring,
  }) => PrismRubberBand(
    limit: limit ?? this.limit,
    coefficient: coefficient ?? this.coefficient,
    releaseSpring: releaseSpring ?? this.releaseSpring,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<double>('limit', limit, defaultValue: 55))
      ..add(
        DiagnosticsProperty<double>(
          'coefficient',
          coefficient,
          defaultValue: 0.55,
        ),
      )
      ..add(DiagnosticsProperty<PrismSpring>('releaseSpring', releaseSpring));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismRubberBand &&
          other.limit == limit &&
          other.coefficient == coefficient &&
          other.releaseSpring == releaseSpring;

  @override
  int get hashCode => Object.hash(limit, coefficient, releaseSpring);
}

/// Non-uniform scale and drift produced by [PrismStretchPhysics].
@immutable
class PrismStretchTransform with Diagnosticable {
  /// Creates a stretch transform from axis scales and translational drift.
  const new({this.scaleX = 1, this.scaleY = 1, this.offset = Offset.zero});

  /// Neutral transform with unit scale and zero offset.
  static const PrismStretchTransform identity = PrismStretchTransform();

  /// Horizontal scale factor.
  final double scaleX;

  /// Vertical scale factor.
  final double scaleY;

  /// Translational drift in logical pixels.
  final Offset offset;

  /// Whether this transform applies no scale or translation.
  bool get isIdentity => scaleX == 1 && scaleY == 1 && offset == Offset.zero;

  /// Average scale across both axes.
  double get averageScale => (scaleX + scaleY) * 0.5;

  /// Builds a [Matrix4] applying [offset] and scale anchored at [alignment].
  Matrix4 matrixFor(Size size, {Alignment alignment = Alignment.center}) {
    if (isIdentity) return Matrix4.identity();
    final pivot = alignment.alongSize(size);
    return Matrix4.translationValues(
        pivot.dx + offset.dx,
        pivot.dy + offset.dy,
        0,
      )
      ..scaleByDouble(scaleX, scaleY, 1, 1)
      ..translateByDouble(-pivot.dx, -pivot.dy, 0, 1);
  }

  /// Linearly interpolates between [a] and [b].
  static PrismStretchTransform? lerp(
    PrismStretchTransform? a,
    PrismStretchTransform? b,
    double t,
  ) {
    if (a == null && b == null) return null;
    final from = a ?? identity;
    final to = b ?? identity;
    return PrismStretchTransform(
      scaleX: ui.lerpDouble(from.scaleX, to.scaleX, t)!,
      scaleY: ui.lerpDouble(from.scaleY, to.scaleY, t)!,
      offset: Offset.lerp(from.offset, to.offset, t)!,
    );
  }

  /// Returns a copy with specified fields replaced.
  PrismStretchTransform copyWith({
    double? scaleX,
    double? scaleY,
    Offset? offset,
  }) => PrismStretchTransform(
    scaleX: scaleX ?? this.scaleX,
    scaleY: scaleY ?? this.scaleY,
    offset: offset ?? this.offset,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<double>('scaleX', scaleX, defaultValue: 1))
      ..add(DiagnosticsProperty<double>('scaleY', scaleY, defaultValue: 1))
      ..add(
        DiagnosticsProperty<Offset>(
          'offset',
          offset,
          defaultValue: Offset.zero,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismStretchTransform &&
          other.scaleX == scaleX &&
          other.scaleY == scaleY &&
          other.offset == offset;

  @override
  int get hashCode => Object.hash(scaleX, scaleY, offset);
}

/// Axes permitted to deform under [PrismStretchPhysics].
enum PrismStretchAxes {
  /// Stretch along both horizontal and vertical axes.
  both,

  /// Stretch horizontally only.
  horizontal,

  /// Stretch vertically only.
  vertical,
}

/// Size-adaptive rubber-band stretch physics matching iOS interactive glass.
@immutable
class PrismStretchPhysics with Diagnosticable {
  /// Creates native-style stretch physics with rubber-band saturation.
  const new({
    this.pressScale,
    this.maxStretch = 0.1,
    this.insideRate,
    this.outsideRate = 0.0195,
    this.driftFactor = 1,
    this.crossAxisCompression = 1,
    this.axes = PrismStretchAxes.both,
    this.directTracking = false,
    this.trackingSpring,
    this.releaseSpring,
    this.rubberBand,
  }) : assert(
         pressScale == null || pressScale >= 0.5,
         'pressScale must be at least 0.5.',
       ),
       assert(
         maxStretch >= 0 && maxStretch < 1,
         'maxStretch must be in [0, 1).',
       ),
       assert(
         insideRate == null || insideRate >= 0,
         'insideRate must be non-negative.',
       ),
       assert(outsideRate >= 0, 'outsideRate must be non-negative.'),
       assert(driftFactor >= 0, 'driftFactor must be non-negative.'),
       assert(
         crossAxisCompression >= 0 && crossAxisCompression <= 2,
         'crossAxisCompression must be in [0, 2].',
       ),
       _directRubberBand = false;

  /// Creates stretch physics driven directly by a [PrismRubberBand] curve.
  const new rubberBand({
    PrismRubberBand this.rubberBand = PrismRubberBand.sheet,
    this.pressScale = 1,
    this.maxStretch = 0.03,
    this.driftFactor = 1,
    this.crossAxisCompression = 0,
    this.axes = PrismStretchAxes.both,
    this.directTracking = true,
    this.trackingSpring,
    this.releaseSpring,
  }) : assert(
         pressScale == null || pressScale >= 0.5,
         'pressScale must be at least 0.5.',
       ),
       assert(
         maxStretch >= 0 && maxStretch < 1,
         'maxStretch must be in [0, 1).',
       ),
       assert(driftFactor >= 0, 'driftFactor must be non-negative.'),
       assert(
         crossAxisCompression >= 0 && crossAxisCompression <= 2,
         'crossAxisCompression must be in [0, 2].',
       ),
       insideRate = null,
       outsideRate = 0,
       _directRubberBand = true;

  /// Exact iOS interactive Liquid Glass stretch physics.
  static const PrismStretchPhysics native = PrismStretchPhysics();

  /// Vertical rubber-band stretch preset tuned for bottom sheets and panels.
  static const PrismStretchPhysics sheet = PrismStretchPhysics.rubberBand(
    axes: PrismStretchAxes.vertical,
  );

  /// Neutral physics that disables press scaling and drag stretch.
  static const PrismStretchPhysics none = PrismStretchPhysics(
    pressScale: 1,
    maxStretch: 0,
    outsideRate: 0,
    driftFactor: 0,
    crossAxisCompression: 0,
  );

  /// Optional press growth scale factor; null resolves adaptively from size.
  final double? pressScale;

  /// Asymptotic fractional scale deformation ceiling per axis.
  final double maxStretch;

  /// Optional elongation rate per drag point inside the element half-extent.
  final double? insideRate;

  /// Elongation rate per drag point past the element half-extent.
  final double outsideRate;

  /// Multiplier applied to translational drift toward the pointer.
  final double driftFactor;

  /// Cross-axis volume-preservation factor (`1` matches native glass).
  final double crossAxisCompression;

  /// Axes allowed to respond to drag input.
  final PrismStretchAxes axes;

  /// Whether live pointer drags track 1:1 without tracking-spring lag.
  final bool directTracking;

  /// Optional tracking spring; null resolves adaptively from size.
  final PrismSpring? trackingSpring;

  /// Optional release spring; null resolves adaptively from size.
  final PrismSpring? releaseSpring;

  /// Optional rubber-band curve for saturation or direct elongation.
  final PrismRubberBand? rubberBand;

  final bool _directRubberBand;

  static const double _smallDim = 44;
  static const double _largeDim = 160;
  static const double _ultraSmallMax = 80;

  static double _liftPoints(Size size) {
    if (size.longestSide <= _ultraSmallMax) return 16;
    final tShort = ((size.shortestSide - _smallDim) / (_largeDim - _smallDim))
        .clamp(0.0, 1.0);
    return ui.lerpDouble(16, 4, tShort)!;
  }

  /// Resolves the resting press growth scale for [size].
  double pressScaleFor(Size size) {
    if (pressScale case final explicit?) return explicit;
    final longest = size.longestSide;
    if (longest <= 0 || !longest.isFinite) return 1;
    return 1 + _liftPoints(size) / longest;
  }

  /// Resolves the tracking spring for [size].
  PrismSpring trackingSpringFor(Size size) {
    if (trackingSpring case final explicit?) return explicit;
    final longest = size.longestSide;
    final tLong = longest <= _ultraSmallMax
        ? 0.0
        : ((longest - _smallDim) / (_largeDim - _smallDim)).clamp(0.0, 1.0);
    final responseMs = ui.lerpDouble(262, 314, tLong)!.round();
    return PrismSpring(
      response: Duration(milliseconds: responseMs),
      bounce: 0.375,
    );
  }

  /// Resolves the release spring for [size].
  PrismSpring releaseSpringFor(Size size) {
    if (releaseSpring case final explicit?) return explicit;
    if (_directRubberBand && rubberBand != null) {
      return rubberBand!.releaseSpring;
    }
    final longest = size.longestSide;
    final tLong = longest <= _ultraSmallMax
        ? 0.0
        : ((longest - _smallDim) / (_largeDim - _smallDim)).clamp(0.0, 1.0);
    final responseMs = ui.lerpDouble(400, 360, tLong)!.round();
    final dampingRatio = ui.lerpDouble(0.375, 0.6, tLong)!;
    return PrismSpring(
      response: Duration(milliseconds: responseMs),
      bounce: (1 - dampingRatio).clamp(0.0, 0.99),
    );
  }

  double _axisStrain(
    double delta,
    double axisExtent,
    double longest,
    double baseScale,
    double liftPoints, [
    double? reach,
  ]) {
    if (delta == 0 || maxStretch <= 0 || axisExtent <= 0 || longest <= 0) {
      return 0;
    }
    final magnitude = delta.abs();
    if (_directRubberBand) {
      final curve = rubberBand ?? PrismRubberBand.sheet;
      final dampedPts = curve.transform(magnitude);
      final rawStrain = dampedPts / axisExtent;
      final knee = maxStretch * 0.75;
      final cap = PrismRubberBand(limit: maxStretch - knee, coefficient: 1);
      return cap.clamp(rawStrain, 0, knee);
    }
    final half = reach ?? axisExtent * baseScale * 0.5;
    final inside = math.min(magnitude, half);
    final outside = math.max(0, magnitude - half);
    final inSlope = insideRate ?? (0.0003 * liftPoints);
    final rawPts = inSlope * inside + outsideRate * outside;
    final rawStrain = rawPts / longest;
    final knee = maxStretch * 0.75;
    final cap =
        rubberBand ?? PrismRubberBand(limit: maxStretch - knee, coefficient: 1);
    return cap.clamp(rawStrain, 0, knee);
  }

  /// Evaluates [size] under [drag]; rubber-band physics ignore [origin].
  PrismStretchTransform evaluate(
    Size size,
    Offset drag, {
    bool pressed = true,
    Offset? origin,
  }) {
    if (size.isEmpty) return PrismStretchTransform.identity;
    if (!pressed && drag == Offset.zero) return PrismStretchTransform.identity;
    final baseScale = pressed ? pressScaleFor(size) : 1.0;
    final liftPoints = _liftPoints(size);
    final longest = size.longestSide;
    final allowX =
        axes == PrismStretchAxes.both || axes == PrismStretchAxes.horizontal;
    final allowY =
        axes == PrismStretchAxes.both || axes == PrismStretchAxes.vertical;
    final dx = allowX ? drag.dx : 0.0;
    final dy = allowY ? drag.dy : 0.0;
    if (_directRubberBand) {
      final curve = rubberBand ?? PrismRubberBand.sheet;
      final dampedX = curve.transform(dx);
      final dampedY = curve.transform(dy);
      final ex = _axisStrain(dx, size.width, longest, baseScale, liftPoints);
      final ey = _axisStrain(dy, size.height, longest, baseScale, liftPoints);
      final scaleX = math.max(0.5, baseScale + ex - ey * crossAxisCompression);
      final scaleY = math.max(0.5, baseScale + ey - ex * crossAxisCompression);
      return PrismStretchTransform(
        scaleX: scaleX,
        scaleY: scaleY,
        offset: Offset(dampedX * driftFactor, dampedY * driftFactor),
      );
    }
    final reachX = origin == null
        ? null
        : (dx < 0 ? origin.dx : size.width - origin.dx).clamp(0.0, size.width) *
              baseScale;
    final reachY = origin == null
        ? null
        : (dy < 0 ? origin.dy : size.height - origin.dy).clamp(
                0.0,
                size.height,
              ) *
              baseScale;
    final ex = _axisStrain(
      dx,
      size.width,
      longest,
      baseScale,
      liftPoints,
      reachX,
    );
    final ey = _axisStrain(
      dy,
      size.height,
      longest,
      baseScale,
      liftPoints,
      reachY,
    );
    final scaleX = math.max(0.5, baseScale + ex - ey * crossAxisCompression);
    final scaleY = math.max(0.5, baseScale + ey - ex * crossAxisCompression);
    final driftX = dx == 0
        ? 0.0
        : (dx.isNegative ? -1.0 : 1.0) * ex * size.width * driftFactor;
    final driftY = dy == 0
        ? 0.0
        : (dy.isNegative ? -1.0 : 1.0) * ey * size.height * driftFactor;
    return PrismStretchTransform(
      scaleX: scaleX,
      scaleY: scaleY,
      offset: Offset(driftX, driftY),
    );
  }

  /// Returns a copy with specified fields replaced.
  PrismStretchPhysics copyWith({
    double? pressScale,
    double? maxStretch,
    double? insideRate,
    double? outsideRate,
    double? driftFactor,
    double? crossAxisCompression,
    PrismStretchAxes? axes,
    bool? directTracking,
    PrismSpring? trackingSpring,
    PrismSpring? releaseSpring,
    PrismRubberBand? rubberBand,
  }) => _directRubberBand
      ? PrismStretchPhysics.rubberBand(
          rubberBand: rubberBand ?? this.rubberBand ?? PrismRubberBand.sheet,
          pressScale: pressScale ?? this.pressScale,
          maxStretch: maxStretch ?? this.maxStretch,
          driftFactor: driftFactor ?? this.driftFactor,
          crossAxisCompression:
              crossAxisCompression ?? this.crossAxisCompression,
          axes: axes ?? this.axes,
          directTracking: directTracking ?? this.directTracking,
          trackingSpring: trackingSpring ?? this.trackingSpring,
          releaseSpring: releaseSpring ?? this.releaseSpring,
        )
      : PrismStretchPhysics(
          pressScale: pressScale ?? this.pressScale,
          maxStretch: maxStretch ?? this.maxStretch,
          insideRate: insideRate ?? this.insideRate,
          outsideRate: outsideRate ?? this.outsideRate,
          driftFactor: driftFactor ?? this.driftFactor,
          crossAxisCompression:
              crossAxisCompression ?? this.crossAxisCompression,
          axes: axes ?? this.axes,
          directTracking: directTracking ?? this.directTracking,
          trackingSpring: trackingSpring ?? this.trackingSpring,
          releaseSpring: releaseSpring ?? this.releaseSpring,
          rubberBand: rubberBand ?? this.rubberBand,
        );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<double>(
          'pressScale',
          pressScale,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'maxStretch',
          maxStretch,
          defaultValue: 0.1,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'insideRate',
          insideRate,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'outsideRate',
          outsideRate,
          defaultValue: 0.0195,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'driftFactor',
          driftFactor,
          defaultValue: 1,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'crossAxisCompression',
          crossAxisCompression,
          defaultValue: 1,
        ),
      )
      ..add(
        EnumProperty<PrismStretchAxes>(
          'axes',
          axes,
          defaultValue: PrismStretchAxes.both,
        ),
      )
      ..add(
        FlagProperty(
          'directTracking',
          value: directTracking,
          ifTrue: 'directTracking',
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'trackingSpring',
          trackingSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'releaseSpring',
          releaseSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismRubberBand>(
          'rubberBand',
          rubberBand,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<bool>('directRubberBand', _directRubberBand));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismStretchPhysics &&
          other.pressScale == pressScale &&
          other.maxStretch == maxStretch &&
          other.insideRate == insideRate &&
          other.outsideRate == outsideRate &&
          other.driftFactor == driftFactor &&
          other.crossAxisCompression == crossAxisCompression &&
          other.axes == axes &&
          other.directTracking == directTracking &&
          other.trackingSpring == trackingSpring &&
          other.releaseSpring == releaseSpring &&
          other.rubberBand == rubberBand &&
          other._directRubberBand == _directRubberBand;

  @override
  int get hashCode => Object.hash(
    pressScale,
    maxStretch,
    insideRate,
    outsideRate,
    driftFactor,
    crossAxisCompression,
    axes,
    directTracking,
    trackingSpring,
    releaseSpring,
    rubberBand,
    _directRubberBand,
  );
}
