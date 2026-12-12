import 'package:flutter/foundation.dart';

import 'package:liquid_prism/src/core/lerp.dart';

/// Geometry overrides for color wells.
///
/// {@category Theming & Styles}
@immutable
class PrismColorWellStyle with Diagnosticable {
  /// Creates overrides; null fields inherit.
  const new({this.size, this.ringWidth, this.ringGap})
    : assert(size == null || size > 0, 'Size must be positive.'),
      assert(
        ringWidth == null || ringWidth >= 0,
        'Ring width must be non-negative.',
      ),
      assert(ringGap == null || ringGap >= 0, 'Ring gap must be non-negative.');

  /// Diameter of the well; default 28.
  final double? size;

  /// Width of the hue ring; default 3.
  final double? ringWidth;

  /// Clear space between the hue ring and the color swatch; default 2.
  final double? ringGap;

  /// Returns a copy with the given fields replaced.
  PrismColorWellStyle copyWith({
    double? size,
    double? ringWidth,
    double? ringGap,
  }) => PrismColorWellStyle(
    size: size ?? this.size,
    ringWidth: ringWidth ?? this.ringWidth,
    ringGap: ringGap ?? this.ringGap,
  );

  /// Returns this style with non-null fields of [other] applied.
  PrismColorWellStyle merge(PrismColorWellStyle? other) => other == null
      ? this
      : PrismColorWellStyle(
          size: other.size ?? size,
          ringWidth: other.ringWidth ?? ringWidth,
          ringGap: other.ringGap ?? ringGap,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismColorWellStyle? lerp(
    PrismColorWellStyle? a,
    PrismColorWellStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismColorWellStyle(
      size: prismLerpDouble(a?.size, b?.size, t, min: double.minPositive),
      ringWidth: prismLerpDouble(a?.ringWidth, b?.ringWidth, t, min: 0),
      ringGap: prismLerpDouble(a?.ringGap, b?.ringGap, t, min: 0),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<double>('size', size, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('ringWidth', ringWidth, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>('ringGap', ringGap, defaultValue: null),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismColorWellStyle &&
          other.size == size &&
          other.ringWidth == ringWidth &&
          other.ringGap == ringGap;

  @override
  int get hashCode => Object.hash(size, ringWidth, ringGap);
}
