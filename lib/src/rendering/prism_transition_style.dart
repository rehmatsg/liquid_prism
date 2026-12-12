/// @docImport 'package:liquid_prism/src/rendering/glass_group.dart';
/// @docImport 'package:liquid_prism/src/rendering/prism_transition.dart';
library;

import 'package:flutter/foundation.dart';
import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_spring.dart';

/// Enter and exit animation mode for [PrismVisibility].
///
/// {@category Surfaces & Glass}
enum PrismTransition {
  /// Shows or hides content immediately.
  identity,

  /// Fades glass in where it sits, settling from a slightly larger size.
  materialize,

  /// Grows glass out of the nearest glass in the same [PrismGroup].
  matchedGeometry,
}

/// Timing, blur and geometry overrides for [PrismVisibility].
///
/// {@category Surfaces & Glass}
@immutable
class PrismTransitionStyle with Diagnosticable {
  /// Creates a partial transition style override.
  const new({
    this.enterSpring,
    this.exitSpring,
    this.contentBlur,
    this.materializeScale,
    this.matchedScale,
    this.pulse,
  }) : assert(
         contentBlur == null || contentBlur >= 0,
         'contentBlur must be null or nonnegative',
       ),
       assert(
         materializeScale == null || materializeScale > 0,
         'materializeScale must be null or positive',
       ),
       assert(
         matchedScale == null || matchedScale > 0,
         'matchedScale must be null or positive',
       ),
       assert(pulse == null || pulse >= 0, 'pulse must be null or nonnegative');

  /// Spring animating material entry.
  final PrismSpring? enterSpring;

  /// Spring animating material exit.
  final PrismSpring? exitSpring;

  /// Foreground content blur sigma when presence is zero.
  final double? contentBlur;

  /// Scale materializing glass starts from and leaves at.
  final double? materializeScale;

  /// Scale matched glass has on its neighbour's centre.
  final double? matchedScale;

  /// Peak fraction the neighbour swells by as matched glass leaves or joins.
  final double? pulse;

  /// Returns a copy with specified fields replaced.
  PrismTransitionStyle copyWith({
    PrismSpring? enterSpring,
    PrismSpring? exitSpring,
    double? contentBlur,
    double? materializeScale,
    double? matchedScale,
    double? pulse,
  }) => PrismTransitionStyle(
    enterSpring: enterSpring ?? this.enterSpring,
    exitSpring: exitSpring ?? this.exitSpring,
    contentBlur: contentBlur ?? this.contentBlur,
    materializeScale: materializeScale ?? this.materializeScale,
    matchedScale: matchedScale ?? this.matchedScale,
    pulse: pulse ?? this.pulse,
  );

  /// Merges non-null fields from [other] over this style.
  PrismTransitionStyle merge(PrismTransitionStyle? other) => other == null
      ? this
      : PrismTransitionStyle(
          enterSpring: other.enterSpring ?? enterSpring,
          exitSpring: other.exitSpring ?? exitSpring,
          contentBlur: other.contentBlur ?? contentBlur,
          materializeScale: other.materializeScale ?? materializeScale,
          matchedScale: other.matchedScale ?? matchedScale,
          pulse: other.pulse ?? pulse,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismTransitionStyle? lerp(
    PrismTransitionStyle? a,
    PrismTransitionStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    return PrismTransitionStyle(
      enterSpring: PrismSpring.lerp(a?.enterSpring, b?.enterSpring, t),
      exitSpring: PrismSpring.lerp(a?.exitSpring, b?.exitSpring, t),
      contentBlur: prismLerpDouble(a?.contentBlur, b?.contentBlur, t, min: 0),
      materializeScale: prismLerpDouble(
        a?.materializeScale,
        b?.materializeScale,
        t,
        min: double.minPositive,
      ),
      matchedScale: prismLerpDouble(
        a?.matchedScale,
        b?.matchedScale,
        t,
        min: double.minPositive,
      ),
      pulse: prismLerpDouble(a?.pulse, b?.pulse, t, min: 0),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'enterSpring',
          enterSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>(
          'exitSpring',
          exitSpring,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'contentBlur',
          contentBlur,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'materializeScale',
          materializeScale,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<double>(
          'matchedScale',
          matchedScale,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('pulse', pulse, defaultValue: null));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismTransitionStyle &&
          other.enterSpring == enterSpring &&
          other.exitSpring == exitSpring &&
          other.contentBlur == contentBlur &&
          other.materializeScale == materializeScale &&
          other.matchedScale == matchedScale &&
          other.pulse == pulse;

  @override
  int get hashCode => Object.hash(
    enterSpring,
    exitSpring,
    contentBlur,
    materializeScale,
    matchedScale,
    pulse,
  );
}
