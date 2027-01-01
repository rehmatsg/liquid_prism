import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/core/prism_optics.dart';
import 'package:liquid_prism/src/theme/native_colors.dart';

/// Stable role identifiers consumed by the optical shaders.
@internal
enum PrismRole {
  surface(0),
  button(1),
  tabBar(2),
  tabLens(3),
  controlThumb(4),
  segmentLens(5),
  toolbar(7),
  searchField(8),
  sliderLens(9),
  controlLensUnminified(10);

  new(this.shaderId);

  /// Explicit role value in the shader ABI.
  final double shaderId;
}

@internal
abstract final class GlassTint {
  static const double standard = 0.5;

  static const List<double> amounts = <double>[0, .25, .5, .75, 1];

  static const List<double> regularLighten = <double>[
    0.6749999523162842,
    0.7874999642372131,
    0.8999999761581421,
    0.8999999761581421,
    0.8999999761581421,
  ];

  static const List<double> regularNormal = <double>[0, .25, .5, .75, 1];

  static const List<double> regularFaceFill = <double>[0, .1, .2, .35, .5];

  static const List<double> clearBlurRadius = <double>[0, .375, .75, .75, .75];

  static const List<double> clearFillNormal = <double>[0, 0, 0, .5, 1];

  static double sample(List<double> values, double t) {
    final x = t.clamp(0.0, 1.0);
    for (var i = 1; i < amounts.length; i++) {
      if (x <= amounts[i]) {
        final f = (x - amounts[i - 1]) / (amounts[i] - amounts[i - 1]);
        return values[i - 1] + (values[i] - values[i - 1]) * f;
      }
    }
    return values.last;
  }

  static const double increasedContrast = 1;
  static const double increasedContrastDarkFill = .88;
  static const double increasedContrastDarkGray = .104;

  static double resolve(double? theme, double? device) =>
      (theme ?? device ?? standard).clamp(0.0, 1.0);
}

@internal
const contrastTintMatrices = <(bool, int), List<double>>{
  (false, 0x1E6EF4): [
    0.025176,
    0.084695,
    0.00855,
    -0.004231,
    0.044758,
    0.150568,
    0.0152,
    0.21775,
    0.064339,
    0.216442,
    0.02185,
    0.651496,
  ],
  (true, 0x5CB8FF): [
    0.059056,
    0.198667,
    0.020056,
    0.319608,
    0.023622,
    0.079467,
    0.008022,
    0.705882,
    0,
    0,
    0,
    1,
  ],
};

@immutable
@internal
final class FrostPass {
  const new(
    this.sigma, {
    this.opacity = 1,
    this.blendMode = BlendMode.srcOver,
    this.depthFade = false,
  }) : fill = false;

  const new fill(
    this.sigma, [
    this.opacity = 1,
    this.blendMode = BlendMode.srcOver,
  ]) : depthFade = false,
       fill = true;
  final double sigma;
  final double opacity;
  final BlendMode blendMode;

  final bool depthFade;
  final bool fill;

  bool get covers =>
      opacity >= 1 && blendMode == BlendMode.srcOver && !depthFade;

  FrostPass scaled(double factor) => fill
      ? FrostPass.fill(sigma, opacity * factor, blendMode)
      : FrostPass(
          sigma * factor,
          opacity: opacity,
          blendMode: blendMode,
          depthFade: depthFade,
        );

  @override
  bool operator ==(Object other) =>
      other is FrostPass &&
      other.sigma == sigma &&
      other.opacity == opacity &&
      other.blendMode == blendMode &&
      other.depthFade == depthFade &&
      other.fill == fill;

  @override
  int get hashCode => Object.hash(sigma, opacity, blendMode, depthFade, fill);

  @override
  String toString() =>
      'FrostPass${fill ? '.fill' : ''}($sigma, $opacity, ${blendMode.name}'
      '${depthFade ? ', depth' : ''})';

  static const double engineSigmaScale = 1.16;

  static const double _nativeSelectionSigma = 2 * engineSigmaScale;
  static const double _coveringSigma = 3;

  static double selectionSigmaOver(double frost) =>
      frost >= _coveringSigma ? 0 : _nativeSelectionSigma;

  static const double regularBaseSigma = 10 * engineSigmaScale;
  static const double regularFillSigma = 16 * engineSigmaScale;

  static List<FrostPass> resolve({
    required double kind,
    required bool dark,
    required double frost,
    required double? tint,
  }) {
    if (tint == null || (kind != 1 && kind != 2)) {
      return frost > 0.05 ? [FrostPass(frost)] : const [];
    }
    if (kind == 1) {
      if (frost <= .05) return const [];
      final fill = frost * regularFillSigma / regularBaseSigma;
      final normal = GlassTint.sample(GlassTint.regularNormal, tint);
      if (normal >= 1) return [FrostPass.fill(fill)];
      return [
        FrostPass(frost, depthFade: true),
        FrostPass.fill(
          fill,
          GlassTint.sample(GlassTint.regularLighten, tint),
          dark ? BlendMode.darken : BlendMode.lighten,
        ),
        if (normal > 0) FrostPass.fill(fill, normal),
      ];
    }
    final radius = GlassTint.sample(GlassTint.clearBlurRadius, tint);
    final base =
        frost *
        radius /
        GlassTint.sample(GlassTint.clearBlurRadius, GlassTint.standard);
    final fill = GlassTint.sample(GlassTint.clearFillNormal, tint);
    if (fill >= 1) return const [FrostPass.fill(PrismRecipe.blurFillFrost)];
    return [
      if (base > 0.05) FrostPass(base),
      if (fill > 0) FrostPass.fill(PrismRecipe.blurFillFrost, fill),
    ];
  }

  static double effectiveSigma(List<FrostPass> passes) {
    var sigma = 0.0;
    for (final pass in passes) {
      if (pass.covers) {
        sigma = pass.sigma;
      } else if (pass.blendMode == BlendMode.srcOver && !pass.depthFade) {
        sigma = math.min(sigma, pass.sigma);
      }
    }
    return sigma;
  }
}

/// Resolved material inputs and shader state for one surface.
@immutable
@internal
final class PrismRecipe {
  const new(
    this.kind,
    this.dark,
    this.role,
    this.tintMatrix,
    this.tintAlpha, {
    this.presence = 1,
    this.lensRim = 0,
    this.underlay = 0,
    this.faceFill = .2,
    this.faceGray = 1,
    this.tintAmount = GlassTint.standard,
    this.shadow = true,
    this.opaque,
    this.highContrast = false,
  });

  factory resolve(
    PrismGlass glass,
    Brightness brightness,
    PrismRole role, {
    required bool customOptics,
    bool disabledProminent = false,
    bool reduceTransparency = false,
    bool highContrast = false,
  }) {
    final dark = brightness == Brightness.dark;
    final tint = glass.tintColor;
    final rgb = tint == null ? 0 : tint.toARGB32() & 0xFFFFFF;
    final disabledScale = dark ? .3086487948894501 : .30867475271224976;
    final disabledBias = dark ? .31474554538726807 : .285163551568985;
    final matrix = disabledProminent
        ? <double>[
            disabledScale,
            0,
            0,
            disabledBias,
            0,
            disabledScale,
            0,
            disabledBias,
            0,
            0,
            disabledScale,
            disabledBias,
          ]
        : nativeTintMatrices[(
                glass.variant == PrismGlassVariant.clear,
                dark,
                rgb,
              )] ??
              (highContrast && glass.variant != PrismGlassVariant.clear
                  ? contrastTintMatrices[(dark, rgb)]
                  : null);
    final fallback = <double>[
      for (final component in [tint?.r ?? 0, tint?.g ?? 0, tint?.b ?? 0]) ...[
        0.12 * (1 - component) * 0.2126,
        0.12 * (1 - component) * 0.7152,
        0.12 * (1 - component) * 0.0722,
        component * 0.94,
      ],
    ];
    final materialKind = glass.variant == PrismGlassVariant.clear ? 2.0 : 1.0;
    final kind = switch (role) {
      PrismRole.toolbar || PrismRole.searchField => materialKind,
      PrismRole.controlThumb ||
      PrismRole.segmentLens ||
      PrismRole.tabLens ||
      PrismRole.sliderLens ||
      PrismRole.controlLensUnminified => 3.0,
      _ => customOptics ? 0.0 : materialKind,
    };
    return PrismRecipe(
      kind,
      dark,
      role,
      matrix ?? fallback,
      disabledProminent
          ? (dark ? .3499999940395355 : .44999998807907104)
          : tint?.a ?? 0,
      opaque: !reduceTransparency
          ? null
          : disabledProminent
          ? NativeOpaqueGlass.disabledProminent(dark: dark)
          : Color.alphaBlend(
              tint ?? const Color(0x00000000),
              NativeOpaqueGlass.fill(dark: dark),
            ),
      highContrast: highContrast,
    );
  }

  final double kind;

  bool get isLens => kind == 3;
  final bool dark;
  final PrismRole role;

  final List<double> tintMatrix;
  final double tintAlpha;

  final double presence;

  final double lensRim;

  final double underlay;

  final double faceFill;
  final double faceGray;
  final double tintAmount;
  final bool shadow;

  final Color? opaque;

  final bool highContrast;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismRecipe &&
          other.kind == kind &&
          other.dark == dark &&
          other.role == role &&
          other.tintAlpha == tintAlpha &&
          other.presence == presence &&
          other.lensRim == lensRim &&
          other.underlay == underlay &&
          other.faceFill == faceFill &&
          other.faceGray == faceGray &&
          other.tintAmount == tintAmount &&
          other.shadow == shadow &&
          other.opaque == opaque &&
          other.highContrast == highContrast &&
          listEquals(other.tintMatrix, tintMatrix);

  @override
  int get hashCode => Object.hash(
    kind,
    dark,
    role,
    tintAlpha,
    presence,
    lensRim,
    underlay,
    faceFill,
    faceGray,
    tintAmount,
    shadow,
    opaque,
    highContrast,
    Object.hashAll(tintMatrix),
  );

  PrismRecipe _copyWith({
    double? presence,
    double? lensRim,
    double? underlay,
    double? faceFill,
    double? faceGray,
    double? tintAmount,
    bool? shadow,
  }) => PrismRecipe(
    kind,
    dark,
    role,
    tintMatrix,
    tintAlpha,
    presence: presence ?? this.presence,
    lensRim: lensRim ?? this.lensRim,
    underlay: underlay ?? this.underlay,
    faceFill: faceFill ?? this.faceFill,
    faceGray: faceGray ?? this.faceGray,
    tintAmount: tintAmount ?? this.tintAmount,
    shadow: shadow ?? this.shadow,
    opaque: opaque,
    highContrast: highContrast,
  );

  PrismRecipe withTint(double tint) {
    final amount = highContrast ? GlassTint.increasedContrast : tint;
    return _copyWith(
      faceFill: !dark
          ? GlassTint.sample(GlassTint.regularFaceFill, amount)
          : highContrast
          ? GlassTint.increasedContrastDarkFill
          : math.max(amount - .5, 0),
      faceGray: !dark
          ? 1
          : highContrast
          ? GlassTint.increasedContrastDarkGray
          : (amount - .5).abs() * .25,
      tintAmount: amount,
    );
  }

  PrismRecipe withUnderlay(double value) =>
      value == underlay ? this : _copyWith(underlay: value);

  PrismRecipe withPresence(double value) =>
      value == presence ? this : _copyWith(presence: value);

  PrismRecipe withLensRim(double value) =>
      value == lensRim ? this : _copyWith(lensRim: value);
  PrismRecipe withShadow(bool value) =>
      value == shadow ? this : _copyWith(shadow: value);

  bool get usesNativeControlShadow => kind != 0 && role != PrismRole.surface;
  double get shadowStrength =>
      presence *
      (shadow && kind != 3 && !(kind == 2 && role == PrismRole.surface)
          ? 1
          : 0);

  static const double regularFrost = FrostPass.regularBaseSigma;
  static const double blurFillFrost = 12;

  PrismOptics get optics => kind == 2
      ? PrismOptics.clear.copyWith(
          tint: const Color(0x00000000),
          brightness: 0,
          saturation: 1,

          reflection: 0,
        )
      : const PrismOptics(
          refraction: 48,
          frost: regularFrost,
          brightness: 0,
          tint: Color(0x00000000),
          saturation: 1,

          reflection: 0,
        );
  static const int uniformCount = 20;

  @visibleForTesting
  List<double> get uniforms {
    final values = Float64List(uniformCount);
    writeUniforms(values, 0);
    return values;
  }

  void writeUniforms(List<double> out, int at) {
    out
      ..[at] = kind
      ..[at + 1] = dark ? 1 : 0
      ..[at + 2] = role.shaderId
      ..[at + 3] = tintAlpha
      ..setRange(at + 4, at + 16, tintMatrix)
      ..[at + 16] = 0
      ..[at + 17] = 0
      ..[at + 18] = 1 - presence
      ..[at + 19] = lensRim;
  }

  @visibleForTesting
  List<double> get faceUniforms => faceUniformsFor(64);

  @visibleForTesting
  List<double> faceUniformsFor(double extent) {
    final values = Float64List(4);
    writeFaceUniforms(values, 0, extent);
    return values;
  }

  void writeFaceUniforms(List<double> out, int at, double extent) {
    final size = ((extent - 64) / 40).clamp(0.0, 1.0);
    final limit = dark
        ? .6 - .25 * size + .2 * size * math.max(.5 - tintAmount, 0)
        : 1 + NativeGlassDepth.lightGain * NativeGlassDepth.amount(extent);
    out
      ..[at] = faceFill
      ..[at + 1] = kind == 0
          ? 0
          : NativeGlassShadow.ringOpacity * shadowStrength
      ..[at + 2] = limit
      ..[at + 3] = faceGray;
  }
}

@internal
abstract final class NativeOpaqueGlass {
  static Color fill({required bool dark}) =>
      dark ? const Color(0xFF141414) : const Color(0xFFFFFFFF);

  static Color disabledProminent({required bool dark}) =>
      dark ? const Color(0xFF2D2D2D) : const Color(0xFFE2E2E2);

  static Color selection({required bool dark}) =>
      dark ? const Color(0xFF000000) : const Color(0xFFEDEDED);

  static Color bar({required bool dark}) =>
      dark ? const Color(0xFF000000) : const Color(0xFFFFFFFF);

  static (Color, Color) rim({required bool dark}) => dark
      ? (const Color(0x33FFFFFF), const Color(0x00FFFFFF))
      : (const Color(0x14000000), const Color(0x4F000000));

  static const double rimWidth = 2 / 3;
}

@internal
abstract final class NativeGlassDepth {
  static double amount(double extent) =>
      ((math.min(extent, 150) - 64) / 120).clamp(0.0, 1.0);

  static double bleedSigma(double extent) =>
      .35 *
      math.min(extent, 150) *
      bleedSigmaPerRadius *
      FrostPass.engineSigmaScale;
  static const double bleedSigmaPerRadius = .9;

  static double bleedRadius(double extent, double fillSigma) {
    final sigma = bleedSigma(extent);
    return math.sqrt(2 * math.max(sigma * sigma - fillSigma * fillSigma, 0));
  }

  static const double bleedBlend = .716;

  static double lens(double extent) => ((extent - 10) / 6).clamp(0.0, 1.0);

  static const double lightGain = .087;
}

@immutable
@internal
final class NativeGlassShadow {
  const new(this.radius, this.opacity);
  factory resolve(double extent, {required bool dark}) {
    final progress = ((extent - 64) / 96).clamp(0.0, 1.0);
    const smallOpacity = 0.03999999910593033;
    final largeOpacity = dark ? 0.6000000238418579 : 0.4000000059604645;
    return NativeGlassShadow(
      4 + 20 * progress,
      smallOpacity + (largeOpacity - smallOpacity) * progress,
    );
  }
  final double radius;
  final double opacity;
  static const NativeGlassShadow control = NativeGlassShadow(
    4,
    0.03999999910593033,
  );
  static const double colorAlpha = 0.30000001192092896;
  static const double offset = 8;
  static const double ringWidth = 4;
  static const double ringRadius = 5;
  static const double ringOpacity = 0.05999999865889549;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NativeGlassShadow &&
          other.radius == radius &&
          other.opacity == opacity;

  @override
  int get hashCode => Object.hash(radius, opacity);
}
