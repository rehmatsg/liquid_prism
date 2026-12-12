import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show ColorProperty;
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';

/// Complete optical parameter packet for custom glass rendering.
///
/// {@category Primitives}
@immutable
class PrismOptics with Diagnosticable {
  /// Creates an optical configuration in logical pixels.
  const new({
    this.edgeWidth = 16,
    this.refraction = 60,
    this.frost = 1.8,
    this.dispersion = 0.2,
    this.brightness = 0.06,
    this.tint = const Color(0x0FFFFFFF),
    this.saturation = 1.12,
    this.light = 1,
    this.reflection = 0.3,
    this.reflectionReach = 30,
    this.splay = 0.12,
  }) : assert(
         edgeWidth > 0 && edgeWidth <= 64,
         'edgeWidth must be in (0, 64].',
       ),
       assert(
         refraction >= 0 && refraction <= 64,
         'refraction must be between 0 and 64.',
       ),
       assert(
         frost >= 0 && frost <= prismMaxBlur,
         'frost must be between 0 and $prismMaxBlur.',
       ),
       assert(
         dispersion >= 0 && dispersion <= 3,
         'dispersion must be between 0 and 3.',
       ),
       assert(
         brightness >= -0.5 && brightness <= 0.5,
         'brightness must be between -0.5 and 0.5.',
       ),
       assert(
         saturation >= 0 && saturation <= 2,
         'saturation must be between 0 and 2.',
       ),
       assert(light >= 0 && light <= 2, 'light must be between 0 and 2.'),
       assert(
         reflection >= 0 && reflection <= 2,
         'reflection must be between 0 and 2.',
       ),
       assert(
         reflectionReach >= 0 && reflectionReach <= 80,
         'reflectionReach must be between 0 and 80.',
       ),
       assert(splay >= 0 && splay <= 1, 'splay must be between 0 and 1.');

  /// Clear optical preset.
  static const PrismOptics clear = PrismOptics();

  /// Frosted optical preset.
  static const PrismOptics frosted = PrismOptics(
    frost: 7,
    tint: Color(0x24FFFFFF),
    refraction: 14,
    dispersion: 0.15,
  );

  /// Smoked dark optical preset.
  static const PrismOptics smoked = PrismOptics(
    frost: 3,
    tint: Color(0x66101C2D),
    light: 1.1,
    reflection: 0.45,
  );

  /// Refracting rim width in logical pixels.
  final double edgeWidth;

  /// Rim displacement magnitude in logical pixels.
  final double refraction;

  /// Backdrop frost blur sigma in logical pixels.
  final double frost;

  /// Rim colour split: red bends 0.2 × this less, blue 0.2 × this more.
  final double dispersion;

  /// Face brightness offset.
  final double brightness;

  /// Face saturation multiplier.
  final double saturation;

  /// Specular rim lighting intensity.
  final double light;

  /// Strength of surroundings mirrored into the rim band.
  final double reflection;

  /// Reach outside the contour sampled for rim reflection.
  final double reflectionReach;

  /// Corner lighting splay factor.
  final double splay;

  /// Surface tint overlay color.
  final Color tint;

  /// Returns a copy with specified fields replaced.
  PrismOptics copyWith({
    double? edgeWidth,
    double? refraction,
    double? frost,
    double? dispersion,
    double? brightness,
    Color? tint,
    double? saturation,
    double? light,
    double? reflection,
    double? reflectionReach,
    double? splay,
  }) => PrismOptics(
    edgeWidth: edgeWidth ?? this.edgeWidth,
    refraction: refraction ?? this.refraction,
    frost: frost ?? this.frost,
    dispersion: dispersion ?? this.dispersion,
    brightness: brightness ?? this.brightness,
    tint: tint ?? this.tint,
    saturation: saturation ?? this.saturation,
    light: light ?? this.light,
    reflection: reflection ?? this.reflection,
    reflectionReach: reflectionReach ?? this.reflectionReach,
    splay: splay ?? this.splay,
  );

  /// Linearly interpolates between [a] and [b].
  static PrismOptics? lerp(PrismOptics? a, PrismOptics? b, double t) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    if (a == null || b == null) return t < 0.5 ? a : b;
    return PrismOptics(
      edgeWidth: prismLerpDouble(
        a.edgeWidth,
        b.edgeWidth,
        t,
        min: double.minPositive,
        max: 64,
      )!,
      refraction: prismLerpDouble(
        a.refraction,
        b.refraction,
        t,
        min: 0,
        max: 64,
      )!,
      frost: prismLerpDouble(a.frost, b.frost, t, min: 0, max: prismMaxBlur)!,
      dispersion: prismLerpDouble(
        a.dispersion,
        b.dispersion,
        t,
        min: 0,
        max: 3,
      )!,
      brightness: prismLerpDouble(
        a.brightness,
        b.brightness,
        t,
        min: -0.5,
        max: 0.5,
      )!,
      tint: Color.lerp(a.tint, b.tint, t)!,
      saturation: prismLerpDouble(
        a.saturation,
        b.saturation,
        t,
        min: 0,
        max: 2,
      )!,
      light: prismLerpDouble(a.light, b.light, t, min: 0, max: 2)!,
      reflection: prismLerpDouble(
        a.reflection,
        b.reflection,
        t,
        min: 0,
        max: 2,
      )!,
      reflectionReach: prismLerpDouble(
        a.reflectionReach,
        b.reflectionReach,
        t,
        min: 0,
        max: 80,
      )!,
      splay: prismLerpDouble(a.splay, b.splay, t, min: 0, max: 1)!,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<double>('edgeWidth', edgeWidth, defaultValue: 16),
      )
      ..add(
        DiagnosticsProperty<double>('refraction', refraction, defaultValue: 60),
      )
      ..add(DiagnosticsProperty<double>('frost', frost, defaultValue: 1.8))
      ..add(
        DiagnosticsProperty<double>(
          'dispersion',
          dispersion,
          defaultValue: 0.2,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'brightness',
          brightness,
          defaultValue: 0.06,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'saturation',
          saturation,
          defaultValue: 1.12,
        ),
      )
      ..add(DiagnosticsProperty<double>('light', light, defaultValue: 1))
      ..add(
        DiagnosticsProperty<double>(
          'reflection',
          reflection,
          defaultValue: 0.3,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'reflectionReach',
          reflectionReach,
          defaultValue: 30,
        ),
      )
      ..add(DiagnosticsProperty<double>('splay', splay, defaultValue: 0.12))
      ..add(ColorProperty('tint', tint));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismOptics &&
          other.edgeWidth == edgeWidth &&
          other.refraction == refraction &&
          other.frost == frost &&
          other.dispersion == dispersion &&
          other.brightness == brightness &&
          other.tint == tint &&
          other.saturation == saturation &&
          other.light == light &&
          other.reflection == reflection &&
          other.reflectionReach == reflectionReach &&
          other.splay == splay;

  @override
  int get hashCode => Object.hash(
    edgeWidth,
    refraction,
    frost,
    dispersion,
    brightness,
    tint,
    saturation,
    light,
    reflection,
    reflectionReach,
    splay,
  );
}

@internal
extension PrismOpticsColors on PrismOptics {
  PrismOptics resolve(PrismColorResolver colors) =>
      copyWith(tint: colors(tint));
}
