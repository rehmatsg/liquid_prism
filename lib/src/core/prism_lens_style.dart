import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';

/// Optics and elevation shared by lifted control handles and selection pills.
///
/// {@category Primitives}
@immutable
class PrismLensStyle with Diagnosticable {
  /// Creates a partial lifted-lens style override.
  const new({
    this.glass,
    this.optics,
    this.blur,
    this.shape,
    this.minifyUnderlay,
    this.shadow,
    this.scaleShadows,
    this.shadowOpacity,
    this.shadowBlur,
    this.shadowOffset,
    this.ringOpacity,
    this.ringBlur,
    this.ringWidth,
    this.ringOffset,
    this.rimWidth,
    this.rimRefraction,
    this.rimLight,
    this.dispersion,
    this.faceBlack,
    this.heldContactShadow,
  }) : assert(
         blur == null || (blur >= 0 && blur <= prismMaxBlur),
         'blur must be between 0 and $prismMaxBlur.',
       ),
       assert(
         rimWidth == null || rimWidth >= 0,
         'rimWidth must be non-negative.',
       ),
       assert(
         rimRefraction == null || rimRefraction >= 0,
         'rimRefraction must be non-negative.',
       ),
       assert(
         rimLight == null || rimLight >= 0,
         'rimLight must be non-negative.',
       ),
       assert(
         dispersion == null || (dispersion >= 0 && dispersion <= 3),
         'dispersion must be between 0 and 3.',
       ),
       assert(
         faceBlack == null || (faceBlack >= 0 && faceBlack <= 1),
         'faceBlack must be between 0 and 1.',
       ),
       assert(
         shadowOpacity == null || (shadowOpacity >= 0 && shadowOpacity <= 1),
         'shadowOpacity must be between 0 and 1.',
       ),
       assert(
         shadowBlur == null || shadowBlur >= 0,
         'shadowBlur must be non-negative.',
       ),
       assert(
         ringOpacity == null || (ringOpacity >= 0 && ringOpacity <= 1),
         'ringOpacity must be between 0 and 1.',
       ),
       assert(
         ringBlur == null || ringBlur >= 0,
         'ringBlur must be non-negative.',
       ),
       assert(
         ringWidth == null || ringWidth >= 0,
         'ringWidth must be non-negative.',
       );

  /// Material recipe for the lifted lens.
  final PrismGlass? glass;

  /// Complete optical override replacing the calculated lens recipe.
  final PrismOptics? optics;

  /// Backdrop frost sigma override in logical pixels.
  final double? blur;

  /// Contour shape of the lens.
  final PrismShape? shape;

  /// Whether content visible beneath the lens minifies while lifted.
  final bool? minifyUnderlay;

  /// Whether resting and lifted exterior shadows are painted.
  final bool? shadow;

  /// Whether shadow metrics scale proportionally with lens height.
  final bool? scaleShadows;

  /// Exterior drop shadow opacity.
  final double? shadowOpacity;

  /// Exterior drop shadow blur sigma.
  final double? shadowBlur;

  /// Exterior drop shadow offset.
  final Offset? shadowOffset;

  /// Outer rim contact ring opacity.
  final double? ringOpacity;

  /// Outer rim contact ring blur sigma.
  final double? ringBlur;

  /// Outer rim contact ring width.
  final double? ringWidth;

  /// Outer rim contact ring offset.
  final Offset? ringOffset;

  /// Refracting rim width scaled from the reference lens height.
  final double? rimWidth;

  /// Rim displacement magnitude at full lift.
  final double? rimRefraction;

  /// Rim lighting highlight strength at full lift.
  final double? rimLight;

  /// Rim dispersion at full lift, as [PrismOptics.dispersion].
  final double? dispersion;

  /// Black-point lift applied to the lens face.
  final double? faceBlack;

  /// Whether a contact shadow stays under the lifted lens.
  final bool? heldContactShadow;

  /// Returns a copy with specified fields replaced.
  PrismLensStyle copyWith({
    PrismGlass? glass,
    PrismOptics? optics,
    double? blur,
    PrismShape? shape,
    bool? minifyUnderlay,
    bool? shadow,
    bool? scaleShadows,
    double? shadowOpacity,
    double? shadowBlur,
    Offset? shadowOffset,
    double? ringOpacity,
    double? ringBlur,
    double? ringWidth,
    Offset? ringOffset,
    double? rimWidth,
    double? rimRefraction,
    double? rimLight,
    double? dispersion,
    double? faceBlack,
    bool? heldContactShadow,
  }) => PrismLensStyle(
    glass: glass ?? this.glass,
    optics: optics ?? this.optics,
    blur: blur ?? this.blur,
    shape: shape ?? this.shape,
    minifyUnderlay: minifyUnderlay ?? this.minifyUnderlay,
    shadow: shadow ?? this.shadow,
    scaleShadows: scaleShadows ?? this.scaleShadows,
    shadowOpacity: shadowOpacity ?? this.shadowOpacity,
    shadowBlur: shadowBlur ?? this.shadowBlur,
    shadowOffset: shadowOffset ?? this.shadowOffset,
    ringOpacity: ringOpacity ?? this.ringOpacity,
    ringBlur: ringBlur ?? this.ringBlur,
    ringWidth: ringWidth ?? this.ringWidth,
    ringOffset: ringOffset ?? this.ringOffset,
    rimWidth: rimWidth ?? this.rimWidth,
    rimRefraction: rimRefraction ?? this.rimRefraction,
    rimLight: rimLight ?? this.rimLight,
    dispersion: dispersion ?? this.dispersion,
    faceBlack: faceBlack ?? this.faceBlack,
    heldContactShadow: heldContactShadow ?? this.heldContactShadow,
  );

  /// Merges non-null fields from [other] over this style.
  PrismLensStyle merge(PrismLensStyle? other) => other == null
      ? this
      : PrismLensStyle(
          glass: other.glass ?? glass,
          optics: other.optics ?? optics,
          blur: other.blur ?? blur,
          shape: other.shape ?? shape,
          minifyUnderlay: other.minifyUnderlay ?? minifyUnderlay,
          shadow: other.shadow ?? shadow,
          scaleShadows: other.scaleShadows ?? scaleShadows,
          shadowOpacity: other.shadowOpacity ?? shadowOpacity,
          shadowBlur: other.shadowBlur ?? shadowBlur,
          shadowOffset: other.shadowOffset ?? shadowOffset,
          ringOpacity: other.ringOpacity ?? ringOpacity,
          ringBlur: other.ringBlur ?? ringBlur,
          ringWidth: other.ringWidth ?? ringWidth,
          ringOffset: other.ringOffset ?? ringOffset,
          rimWidth: other.rimWidth ?? rimWidth,
          rimRefraction: other.rimRefraction ?? rimRefraction,
          rimLight: other.rimLight ?? rimLight,
          dispersion: other.dispersion ?? dispersion,
          faceBlack: other.faceBlack ?? faceBlack,
          heldContactShadow: other.heldContactShadow ?? heldContactShadow,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismLensStyle? lerp(PrismLensStyle? a, PrismLensStyle? b, double t) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismLensStyle(
      glass: PrismGlass.lerp(a?.glass, b?.glass, t),
      optics: PrismOptics.lerp(a?.optics, b?.optics, t),
      blur: prismLerpDouble(a?.blur, b?.blur, t, min: 0, max: prismMaxBlur),
      shape: PrismShape.lerp(a?.shape, b?.shape, t),
      minifyUnderlay: t < 0.5 ? a?.minifyUnderlay : b?.minifyUnderlay,
      shadow: t < 0.5 ? a?.shadow : b?.shadow,
      scaleShadows: t < 0.5 ? a?.scaleShadows : b?.scaleShadows,
      shadowOpacity: prismLerpDouble(
        a?.shadowOpacity,
        b?.shadowOpacity,
        t,
        min: 0,
        max: 1,
      ),
      shadowBlur: prismLerpDouble(a?.shadowBlur, b?.shadowBlur, t, min: 0),
      shadowOffset: prismLerpWhenSet(
        a?.shadowOffset,
        b?.shadowOffset,
        t,
        Offset.lerp,
      ),
      ringOpacity: prismLerpDouble(
        a?.ringOpacity,
        b?.ringOpacity,
        t,
        min: 0,
        max: 1,
      ),
      ringBlur: prismLerpDouble(a?.ringBlur, b?.ringBlur, t, min: 0),
      ringWidth: prismLerpDouble(a?.ringWidth, b?.ringWidth, t, min: 0),
      ringOffset: prismLerpWhenSet(
        a?.ringOffset,
        b?.ringOffset,
        t,
        Offset.lerp,
      ),
      rimWidth: prismLerpDouble(a?.rimWidth, b?.rimWidth, t, min: 0),
      rimRefraction: prismLerpDouble(
        a?.rimRefraction,
        b?.rimRefraction,
        t,
        min: 0,
      ),
      rimLight: prismLerpDouble(a?.rimLight, b?.rimLight, t, min: 0),
      dispersion: prismLerpDouble(
        a?.dispersion,
        b?.dispersion,
        t,
        min: 0,
        max: 3,
      ),
      faceBlack: prismLerpDouble(a?.faceBlack, b?.faceBlack, t, min: 0, max: 1),
      heldContactShadow: t < 0.5 ? a?.heldContactShadow : b?.heldContactShadow,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PrismGlass>('glass', glass, defaultValue: null))
      ..add(
        DiagnosticsProperty<PrismOptics>('optics', optics, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('blur', blur, defaultValue: null))
      ..add(DiagnosticsProperty<PrismShape>('shape', shape, defaultValue: null))
      ..add(
        DiagnosticsProperty<bool>(
          'minifyUnderlay',
          minifyUnderlay,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<bool>('shadow', shadow, defaultValue: null))
      ..add(
        DiagnosticsProperty<bool>(
          'scaleShadows',
          scaleShadows,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'shadowOpacity',
          shadowOpacity,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'shadowBlur',
          shadowBlur,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<Offset>(
          'shadowOffset',
          shadowOffset,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'ringOpacity',
          ringOpacity,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>('ringBlur', ringBlur, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>('ringWidth', ringWidth, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<Offset>(
          'ringOffset',
          ringOffset,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>('rimWidth', rimWidth, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>(
          'rimRefraction',
          rimRefraction,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>('rimLight', rimLight, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>(
          'dispersion',
          dispersion,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>('faceBlack', faceBlack, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'heldContactShadow',
          heldContactShadow,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismLensStyle &&
          other.glass == glass &&
          other.optics == optics &&
          other.blur == blur &&
          other.shape == shape &&
          other.minifyUnderlay == minifyUnderlay &&
          other.shadow == shadow &&
          other.scaleShadows == scaleShadows &&
          other.shadowOpacity == shadowOpacity &&
          other.shadowBlur == shadowBlur &&
          other.shadowOffset == shadowOffset &&
          other.ringOpacity == ringOpacity &&
          other.ringBlur == ringBlur &&
          other.ringWidth == ringWidth &&
          other.ringOffset == ringOffset &&
          other.rimWidth == rimWidth &&
          other.rimRefraction == rimRefraction &&
          other.rimLight == rimLight &&
          other.dispersion == dispersion &&
          other.faceBlack == faceBlack &&
          other.heldContactShadow == heldContactShadow;

  @override
  int get hashCode => Object.hashAll([
    glass,
    optics,
    blur,
    shape,
    minifyUnderlay,
    shadow,
    scaleShadows,
    shadowOpacity,
    shadowBlur,
    shadowOffset,
    ringOpacity,
    ringBlur,
    ringWidth,
    ringOffset,
    rimWidth,
    rimRefraction,
    rimLight,
    dispersion,
    faceBlack,
    heldContactShadow,
  ]);
}
