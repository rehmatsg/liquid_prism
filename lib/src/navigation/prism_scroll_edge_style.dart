import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/lerp.dart';
import 'package:liquid_prism/src/core/prism_motion.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// How a scroll edge effect terminates at a bar's inner boundary.
///
/// {@category Navigation & Chrome}
enum PrismScrollEdgeVariant {
  /// Extends the effect softly beyond the bar.
  soft,

  /// Terminates the effect at the bar boundary.
  hard,
}

/// Appearance and timing overrides for `PrismScrollEdge`.
///
/// [extent], [endExtent] and [plateau] shape only `PrismScrollEdge.fade`;
/// [variant], [falloff], [extension], [floor], [haze], [hazeOpacity],
/// [hairline] and [revealExtent] shape only the effect under a bar.
///
/// {@category Theming & Styles}
@immutable
class PrismScrollEdgeStyle with Diagnosticable {
  /// Creates a partial scroll edge style override.
  const new({
    this.variant,
    this.sigma,
    this.falloff,
    this.extension,
    this.floor,
    this.fadeColor,
    this.fadeOpacity,
    this.haze,
    this.hazeOpacity,
    this.hairline,
    this.revealExtent,
    this.spring,
    this.extent,
    this.endExtent,
    this.plateau,
  }) : assert(sigma == null || sigma >= 0, 'sigma must be >= 0.'),
       assert(falloff == null || falloff >= 0, 'falloff must be >= 0.'),
       assert(extension == null || extension >= 0, 'extension must be >= 0.'),
       assert(
         floor == null || (floor >= 0 && floor <= 1),
         'floor must be >= 0 and <= 1.',
       ),
       assert(
         fadeOpacity == null || (fadeOpacity >= 0 && fadeOpacity <= 1),
         'fadeOpacity must be >= 0 and <= 1.',
       ),
       assert(haze == null || haze >= 0, 'haze must be >= 0.'),
       assert(
         hazeOpacity == null || (hazeOpacity >= 0 && hazeOpacity <= 1),
         'hazeOpacity must be >= 0 and <= 1.',
       ),
       assert(
         revealExtent == null || revealExtent > 0,
         'revealExtent must be > 0.',
       ),
       assert(extent == null || extent >= 0, 'extent must be >= 0.'),
       assert(endExtent == null || endExtent >= 0, 'endExtent must be >= 0.'),
       assert(
         plateau == null || (plateau >= 0 && plateau < 1),
         'plateau must be >= 0 and < 1.',
       );

  /// Resolves the theme style merged with [override].
  @internal
  factory resolve(BuildContext context, PrismScrollEdgeStyle? override) =>
      (PrismTheme.of(context).scrollEdge ?? const PrismScrollEdgeStyle()).merge(
        override,
      );

  /// Soft or hard edge termination.
  final PrismScrollEdgeVariant? variant;

  /// Full-strength Gaussian blur sigma in logical pixels.
  final double? sigma;

  /// Falloff depth from the effect's inner end in logical pixels.
  final double? falloff;

  /// Soft reach past the bar box in logical pixels.
  final double? extension;

  /// Fraction of full strength retained at the inner boundary.
  final double? floor;

  /// Surface color content fades toward.
  final Color? fadeColor;

  /// Maximum fade opacity at the outer edge.
  final double? fadeOpacity;

  /// Heavy haze blur sigma blended into the strip.
  final double? haze;

  /// Opacity of the heavy haze layer.
  final double? hazeOpacity;

  /// Whether the hard variant draws a 1-device-pixel hairline.
  final bool? hairline;

  /// Scroll distance over which the effect fades in.
  final double? revealExtent;

  /// Spring animating scroll-fade presence changes.
  final PrismSpring? spring;

  /// Depth of a scroll fade's start edge in logical pixels.
  final double? extent;

  /// Depth of a scroll fade's end edge; null uses [extent].
  final double? endExtent;

  /// Fraction of a scroll fade's depth held at full strength before falloff.
  final double? plateau;

  /// Default soft blur sigma.
  @internal
  static const double defaultSigma = 3;

  /// Default soft falloff distance.
  @internal
  static const double defaultFalloff = 98;

  /// Default soft reach past the bar box.
  @internal
  static const double defaultExtension = 50;

  /// Default top fade opacity.
  @internal
  static const double defaultFadeOpacity = .5;

  /// Default soft falloff distance of a bottom edge.
  @internal
  static const double defaultBottomFalloff = 120;

  /// Default soft reach of a bottom edge past the bar box.
  @internal
  static const double defaultBottomExtension = 44;

  /// Default bottom fade opacity.
  @internal
  static const double defaultBottomFadeOpacity = .47;

  /// Default heavy haze blur sigma.
  @internal
  static const double defaultHaze = 32;

  /// Default haze opacity.
  @internal
  static const double defaultHazeOpacity = .5;

  /// Default haze plateau fraction.
  @internal
  static const double defaultHazePlateau = .34;

  /// Default scroll distance to full reveal.
  @internal
  static const double defaultRevealExtent = 16;

  /// Default hard blur sigma.
  @internal
  static const double defaultHardSigma = 4;

  /// Default hard falloff distance.
  @internal
  static const double defaultHardFalloff = 51;

  /// Default hard inner floor fraction.
  @internal
  static const double defaultHardFloor = .25;

  /// Default scroll fade depth.
  @internal
  static const double defaultFadeExtent = 56;

  /// Default scroll fade opacity at the outer edge.
  @internal
  static const double defaultScrollFadeOpacity = 1;

  /// Light appearance hairline color.
  @internal
  static const Color hairlineColor = Color(0x1A000000);

  /// Dark appearance hairline color.
  @internal
  static const Color darkHairlineColor = Color(0x1AFFFFFF);

  /// Returns the hairline color for [brightness].
  @internal
  static Color hairlineColorFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkHairlineColor : hairlineColor;

  /// Returns a copy with specified fields replaced.
  PrismScrollEdgeStyle copyWith({
    PrismScrollEdgeVariant? variant,
    double? sigma,
    double? falloff,
    double? extension,
    double? floor,
    Color? fadeColor,
    double? fadeOpacity,
    double? haze,
    double? hazeOpacity,
    bool? hairline,
    double? revealExtent,
    PrismSpring? spring,
    double? extent,
    double? endExtent,
    double? plateau,
  }) => PrismScrollEdgeStyle(
    variant: variant ?? this.variant,
    sigma: sigma ?? this.sigma,
    falloff: falloff ?? this.falloff,
    extension: extension ?? this.extension,
    floor: floor ?? this.floor,
    fadeColor: fadeColor ?? this.fadeColor,
    fadeOpacity: fadeOpacity ?? this.fadeOpacity,
    haze: haze ?? this.haze,
    hazeOpacity: hazeOpacity ?? this.hazeOpacity,
    hairline: hairline ?? this.hairline,
    revealExtent: revealExtent ?? this.revealExtent,
    spring: spring ?? this.spring,
    extent: extent ?? this.extent,
    endExtent: endExtent ?? this.endExtent,
    plateau: plateau ?? this.plateau,
  );

  /// Merges non-null fields from [other] over this style.
  PrismScrollEdgeStyle merge(PrismScrollEdgeStyle? other) => other == null
      ? this
      : copyWith(
          variant: other.variant,
          sigma: other.sigma,
          falloff: other.falloff,
          extension: other.extension,
          floor: other.floor,
          fadeColor: other.fadeColor,
          fadeOpacity: other.fadeOpacity,
          haze: other.haze,
          hazeOpacity: other.hazeOpacity,
          hairline: other.hairline,
          revealExtent: other.revealExtent,
          spring: other.spring,
          extent: other.extent,
          endExtent: other.endExtent,
          plateau: other.plateau,
        );

  /// Linearly interpolates between [a] and [b].
  static PrismScrollEdgeStyle? lerp(
    PrismScrollEdgeStyle? a,
    PrismScrollEdgeStyle? b,
    double t,
  ) {
    if (a == b) return a;
    if (t == 0) return a;
    if (t == 1) return b;
    final discrete = t < 0.5 ? a : b;
    return PrismScrollEdgeStyle(
      variant: discrete?.variant,
      sigma: prismLerpDouble(a?.sigma, b?.sigma, t, min: 0),
      falloff: prismLerpDouble(a?.falloff, b?.falloff, t, min: 0),
      extension: prismLerpDouble(a?.extension, b?.extension, t, min: 0),
      floor: prismLerpDouble(a?.floor, b?.floor, t, min: 0, max: 1),
      fadeColor: prismLerpWhenSet(a?.fadeColor, b?.fadeColor, t, Color.lerp),
      fadeOpacity: prismLerpDouble(
        a?.fadeOpacity,
        b?.fadeOpacity,
        t,
        min: 0,
        max: 1,
      ),
      haze: prismLerpDouble(a?.haze, b?.haze, t, min: 0),
      hazeOpacity: prismLerpDouble(
        a?.hazeOpacity,
        b?.hazeOpacity,
        t,
        min: 0,
        max: 1,
      ),
      hairline: discrete?.hairline,
      revealExtent: prismLerpDouble(
        a?.revealExtent,
        b?.revealExtent,
        t,
        min: double.minPositive,
      ),
      spring: PrismSpring.lerp(a?.spring, b?.spring, t),
      extent: prismLerpDouble(a?.extent, b?.extent, t, min: 0),
      endExtent: prismLerpDouble(a?.endExtent, b?.endExtent, t, min: 0),
      plateau: prismLerpDouble(
        a?.plateau,
        b?.plateau,
        t,
        min: 0,
        max: 1 - 1e-9,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        EnumProperty<PrismScrollEdgeVariant>(
          'variant',
          variant,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('sigma', sigma, defaultValue: null))
      ..add(DiagnosticsProperty<double>('falloff', falloff, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('extension', extension, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('floor', floor, defaultValue: null))
      ..add(ColorProperty('fadeColor', fadeColor, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>(
          'fadeOpacity',
          fadeOpacity,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<double>('haze', haze, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>(
          'hazeOpacity',
          hazeOpacity,
          defaultValue: null,
        ),
      )
      ..add(DiagnosticsProperty<bool>('hairline', hairline, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>(
          'revealExtent',
          revealExtent,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismSpring>('spring', spring, defaultValue: null),
      )
      ..add(DiagnosticsProperty<double>('extent', extent, defaultValue: null))
      ..add(
        DiagnosticsProperty<double>('endExtent', endExtent, defaultValue: null),
      )
      ..add(
        DiagnosticsProperty<double>('plateau', plateau, defaultValue: null),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismScrollEdgeStyle &&
          other.variant == variant &&
          other.sigma == sigma &&
          other.falloff == falloff &&
          other.extension == extension &&
          other.floor == floor &&
          other.fadeColor == fadeColor &&
          other.fadeOpacity == fadeOpacity &&
          other.haze == haze &&
          other.hazeOpacity == hazeOpacity &&
          other.hairline == hairline &&
          other.revealExtent == revealExtent &&
          other.spring == spring &&
          other.extent == extent &&
          other.endExtent == endExtent &&
          other.plateau == plateau;

  @override
  int get hashCode => Object.hash(
    variant,
    sigma,
    falloff,
    extension,
    floor,
    fadeColor,
    fadeOpacity,
    haze,
    hazeOpacity,
    hairline,
    revealExtent,
    spring,
    extent,
    endExtent,
    plateau,
  );
}
